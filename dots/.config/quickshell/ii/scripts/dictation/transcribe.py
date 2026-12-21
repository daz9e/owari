#!/usr/bin/env python3
"""Transcribe a dictation recording with a local onnx-asr model.

    transcribe.py [--models-dir D] [--model ID | --model-path DIR]
                  [--quantization Q] [--language CODE] AUDIO.wav

Reads the 16 kHz mono s16 WAV written by record.py and prints the recognized
text to stdout. Runs on the CPU via ONNX Runtime.

Only uses models from the models folder (see models.py) and never goes online:
a missing model exits with code 3 instead of downloading in the middle of a phrase.
A model that cannot be loaded exits with code 5 and one line on stderr.
"""

import argparse
import contextlib
import os
import sys
import wave
from pathlib import Path

os.environ["HF_HUB_OFFLINE"] = "1"



@contextlib.contextmanager
def quiet_stderr():
    """ONNX Runtime probes the CPU and GPUs on import and logs it from C++."""
    saved = os.dup(2)
    null = os.open(os.devnull, os.O_WRONLY)
    os.dup2(null, 2)
    try:
        yield
    finally:
        os.dup2(saved, 2)
        os.close(saved)
        os.close(null)


with quiet_stderr():
    import numpy as np
    import onnxruntime

    onnxruntime.set_default_logger_severity(3)
    import onnx_asr
    from onnx_asr.utils import LanguageNotSupportedError

import models  # noqa: E402

EXIT_MODEL_MISSING = 3
EXIT_MODEL_BROKEN = 5
SAMPLE_RATE = 16000
# Longer recordings are split on pauses (VAD). GigaAM v4 takes up to ~400 s in
# one pass; models with a shorter window set maxSeconds in the catalog.
MAX_SECONDS = 380.0
WHISPER_MAX_SECONDS = 30.0


def read_wav(path: str) -> np.ndarray:
    with wave.open(path, "rb") as w:
        if w.getsampwidth() != 2 or w.getnchannels() != 1 or w.getframerate() != SAMPLE_RATE:
            raise SystemExit(f"expected 16 kHz mono s16 WAV, got {w.getframerate()} Hz, "
                             f"{w.getnchannels()} ch, {8 * w.getsampwidth()} bit")
        data = w.readframes(w.getnframes())
    return np.frombuffer(data, dtype="<i2").astype(np.float32) / 32768.0


def max_seconds(model_id: str) -> float:
    fallback = WHISPER_MAX_SECONDS if "whisper" in model_id.lower() else MAX_SECONDS
    return models.catalog_entry(model_id).get("maxSeconds", fallback)


def load_vad(root: Path):
    try:
        return onnx_asr.load_vad("silero", path=models.ensure_local(root, models.VAD_ID, None, kind="vad"))
    except (models.ModelMissing, models.Busy):
        print("voice activity model missing, transcribing in one pass", file=sys.stderr)
        return None


def pick_language(model_id: str, language: str) -> str | None:
    """Language to pass to the model, None to let it decide."""
    if language in ("", "auto"):
        return None
    entry = models.catalog_entry(model_id)
    if entry and not (entry["languageSelectable"] and language in entry["languages"]):
        return None
    return language  # models outside the catalog: try, see recognize()


def recognize(model, vad, audio: np.ndarray, language: str | None) -> str:
    try:
        if vad is None:
            return model.recognize(audio, sample_rate=SAMPLE_RATE, language=language)
        segments = model.with_vad(vad).recognize(audio, sample_rate=SAMPLE_RATE, language=language)
        return " ".join(s.text.strip() for s in segments if s.text.strip())
    except LanguageNotSupportedError:
        if language is None:
            raise
        return recognize(model, vad, audio, None)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--models-dir", default="")
    parser.add_argument("--model", default="")
    parser.add_argument("--model-path", default="", help="folder with a model, used instead of --model")
    parser.add_argument("--quantization", default=models.DEFAULT_QUANTIZATION)
    parser.add_argument("--language", default="auto")
    parser.add_argument("audio")
    args = parser.parse_args()

    root = Path(args.models_dir or models.DEFAULT_DIR).expanduser()
    model_id = args.model or next(m["id"] for m in models.catalog() if m["default"])
    quantization = args.quantization or None

    audio = read_wav(args.audio)
    if audio.size == 0:
        return 0

    try:
        if args.model_path:
            path = Path(args.model_path).expanduser()
            if not path.is_dir():
                raise FileNotFoundError(f"no such folder: {path}")
            model_id = path.name
            model = onnx_asr.load_model(None, path=path, quantization=quantization)
        else:
            path = models.ensure_local(root, model_id, quantization)
            model = onnx_asr.load_model(model_id, path=path, quantization=quantization)
    except (models.ModelMissing, models.Busy):
        print(f"model not downloaded: {model_id}", file=sys.stderr)
        return EXIT_MODEL_MISSING
    except Exception as e:
        print((str(e) or e.__class__.__name__).splitlines()[0], file=sys.stderr)
        return EXIT_MODEL_BROKEN

    vad = load_vad(root) if audio.size / SAMPLE_RATE > max_seconds(model_id) else None
    print(recognize(model, vad, audio, pick_language(model_id, args.language)).strip())
    return 0


if __name__ == "__main__":
    sys.exit(main())
