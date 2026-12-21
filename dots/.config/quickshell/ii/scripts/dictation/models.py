#!/usr/bin/env python3
"""Manage the speech recognition models used by voice dictation.

    models.py status   [--dir D] [--id ID]   JSON: catalog models (+ ID if it is not in the catalog)
    models.py download [--dir D] --id ID     download, or resume, a model
    models.py remove   [--dir D] --id ID     delete a model, cancelling its download

Every model lives in D/<id> ("/" becomes "--"). A finished model has a
`.complete` marker holding its quantization. A running download holds an flock on D/.<id>.lock, so it is
visible to other processes and a crashed one never looks like it is running.
`status` only uses the standard library, it is cheap enough to poll.
"""

import argparse
import contextlib
import fcntl
import json
import os
import shutil
import signal
import sys
import time
from pathlib import Path

CATALOG = Path(__file__).resolve().parents[2] / "defaults" / "dictation" / "models.json"
DEFAULT_DIR = Path(os.environ.get("XDG_DATA_HOME") or "~/.local/share") / "illogical-impulse/dictation/models"
COMPLETE = ".complete"
VAD_ID = "silero-vad"
DEFAULT_QUANTIZATION = "int8"


class ModelMissing(Exception):
    """The model is not in the models folder."""


class Busy(Exception):
    """Another process is working on the model."""


def catalog() -> list[dict]:
    return json.loads(CATALOG.read_text(encoding="utf-8"))


def catalog_entry(model_id: str) -> dict:
    return next((m for m in catalog() if m["id"] == model_id), {})


def slug(model_id: str) -> str:
    name = model_id.replace("/", "--")
    if not name or name.startswith("."):
        raise SystemExit(f"invalid model id: {model_id!r}")
    return name


def model_dir(root: Path, model_id: str) -> Path:
    return root / slug(model_id)


def _lock_path(root: Path, model_id: str) -> Path:
    return root / f".{slug(model_id)}.lock"


def _error_path(root: Path, model_id: str) -> Path:
    return root / f".{slug(model_id)}.error"


@contextlib.contextmanager
def locked(root: Path, model_id: str, timeout: float = 0.5):
    """Hold the model's lock. The timeout outlasts the brief probes made by status."""
    root.mkdir(parents=True, exist_ok=True)
    with open(_lock_path(root, model_id), "a+", encoding="utf-8") as f:
        deadline = time.monotonic() + timeout
        while True:
            try:
                fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                if time.monotonic() > deadline:
                    raise Busy(f"{model_id} is already being downloaded") from None
                time.sleep(0.05)
        f.seek(0)
        f.truncate()
        f.write(str(os.getpid()))
        f.flush()
        try:
            yield
        finally:
            f.seek(0)
            f.truncate()


def lock_holder(root: Path, model_id: str) -> int | None:
    """Pid of the process working on the model, if there is one."""
    try:
        with open(_lock_path(root, model_id), encoding="utf-8") as f:
            try:
                fcntl.flock(f, fcntl.LOCK_SH | fcntl.LOCK_NB)
                return None
            except BlockingIOError:
                return int(f.read() or 0) or None
    except (FileNotFoundError, ValueError):
        return None


def is_complete(path: Path, quantization: str | None) -> bool:
    try:
        return (path / COMPLETE).read_text(encoding="utf-8").strip() == (quantization or "")
    except FileNotFoundError:
        return False


def size_on_disk(path: Path) -> int:
    """Bytes written so far, partial files included, preallocated space excluded."""
    total = 0
    for base, _, files in os.walk(path):
        for name in files:
            with contextlib.suppress(FileNotFoundError):
                st = os.stat(os.path.join(base, name))
                total += min(st.st_size, st.st_blocks * 512)
    return total


def model_status(root: Path, entry: dict, quantization: str | None) -> dict:
    model_id = entry["id"]
    path = model_dir(root, model_id)
    installed = is_complete(path, quantization)
    downloading = not installed and lock_holder(root, model_id) is not None
    size = size_on_disk(path)
    progress = None
    if installed:
        progress = 1.0
    elif downloading and entry.get("sizeMB") and entry["quantization"] == quantization:
        progress = round(min(size / (entry["sizeMB"] * 1e6), 0.99), 3)
    error = ""
    if not installed and not downloading:
        with contextlib.suppress(FileNotFoundError):
            error = _error_path(root, model_id).read_text(encoding="utf-8")
    return entry | {
        "path": str(path),
        "installed": installed,
        "downloading": downloading,
        "progress": progress,  # null: not started, or the total size is unknown
        "sizeOnDisk": size,
        "error": error,
    }


def _resolver(kind: str, model_id: str, **options):
    from onnx_asr.model_specs import create_asr_resolver, create_vad_resolver

    return (create_vad_resolver if kind == "vad" else create_asr_resolver)(model_id, **options)


def _link_from_hf_cache(kind: str, model_id: str, quantization: str | None, target: Path) -> None:
    """Reuse files already in the Hugging Face cache (hard links, or copies across filesystems)."""
    files = _resolver(kind, model_id, offline=True).resolve_model(quantization=quantization)
    for file in files.values():
        parts = file.parts
        relative = Path(*parts[parts.index("snapshots") + 2:])
        # Weights of large models may sit in a separate file next to the .onnx
        for source in (file, *file.parent.glob(f"{file.name}?data")):
            dest = target / relative.parent / source.name
            if dest.exists():
                continue
            dest.parent.mkdir(parents=True, exist_ok=True)
            blob = source.resolve()
            try:
                os.link(blob, dest)
            except OSError:
                partial = dest.with_name(f".{dest.name}.partial")
                shutil.copyfile(blob, partial)
                partial.replace(dest)


def _fetch(root: Path, kind: str, model_id: str, quantization: str | None, online: bool) -> Path:
    """Make the model available in its folder. The caller holds the lock."""
    path = model_dir(root, model_id)
    local = {"local_dir": path, "offline": True}
    try:
        _resolver(kind, model_id, **local).resolve_model(quantization=quantization)
    except FileNotFoundError:
        try:
            _link_from_hf_cache(kind, model_id, quantization, path)
            _resolver(kind, model_id, **local).resolve_model(quantization=quantization)
        except FileNotFoundError as e:
            if not online:
                raise ModelMissing(model_id) from e
            _resolver(kind, model_id, local_dir=path, offline=False).resolve_model(quantization=quantization)
    # Download bookkeeping and partial files orphaned by interrupted attempts
    shutil.rmtree(path / ".cache", ignore_errors=True)
    (path / COMPLETE).write_text(quantization or "", encoding="utf-8")
    return path


def ensure_local(root: Path, model_id: str, quantization: str | None, kind: str = "asr") -> Path:
    """Folder of an installed model. Never touches the network; raises ModelMissing or Busy."""
    path = model_dir(root, model_id)
    if is_complete(path, quantization):
        return path
    with locked(root, model_id):
        return _fetch(root, kind, model_id, quantization, online=False)


def explain(e: Exception) -> str:
    """One line about a failed download, for the user."""
    from huggingface_hub.errors import LocalEntryNotFoundError, RepositoryNotFoundError

    if isinstance(e, RepositoryNotFoundError):
        return "no such model on Hugging Face"
    if isinstance(e.__cause__, LocalEntryNotFoundError):  # the hub could not be reached
        return "Hugging Face is unreachable, check the connection"
    return (str(e) or e.__class__.__name__).splitlines()[0][:300]


def download(root: Path, model_id: str, quantization: str | None) -> None:
    # Xet writes in ~256 MB steps, plain HTTP gives a usable progress
    os.environ["HF_HUB_DISABLE_XET"] = "1"
    with locked(root, model_id):
        error = _error_path(root, model_id)
        error.unlink(missing_ok=True)
        try:
            _fetch(root, "asr", model_id, quantization, online=True)
        except Exception as e:
            error.write_text(explain(e), encoding="utf-8")
            raise
    # Small (2 MB) and shared by all models: splits long recordings on pauses
    try:
        with locked(root, VAD_ID, timeout=60):
            _fetch(root, "vad", VAD_ID, None, online=True)
    except Exception as e:
        print(f"voice activity model not downloaded: {e}", file=sys.stderr)


def remove(root: Path, model_id: str) -> None:
    pid = lock_holder(root, model_id)
    if pid:
        with contextlib.suppress(ProcessLookupError):
            os.kill(pid, signal.SIGTERM)
    with locked(root, model_id, timeout=5):
        path = model_dir(root, model_id)
        (path / COMPLETE).unlink(missing_ok=True)
        if path.is_symlink():
            path.unlink()
        elif path.exists():
            shutil.rmtree(path)
        _error_path(root, model_id).unlink(missing_ok=True)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=["status", "download", "remove"])
    parser.add_argument("--dir", default="", help=f"models folder (default: {DEFAULT_DIR})")
    parser.add_argument("--id", default="")
    parser.add_argument("--quantization", default=DEFAULT_QUANTIZATION)
    args = parser.parse_args()
    root = Path(args.dir or DEFAULT_DIR).expanduser()

    if args.action == "status":
        entries = catalog()
        if args.id and all(m["id"] != args.id for m in entries):
            entries.append({"id": args.id, "name": args.id})
        print(json.dumps([model_status(root, m, args.quantization or None) for m in entries], ensure_ascii=False))
        return 0

    if not args.id:
        parser.error("--id is required")
    try:
        if args.action == "download":
            download(root, args.id, args.quantization or None)
        else:
            remove(root, args.id)
    except Busy as e:
        print(e, file=sys.stderr)
        return 4
    except Exception as e:
        print(f"{args.action} failed: {e.__class__.__name__}: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
