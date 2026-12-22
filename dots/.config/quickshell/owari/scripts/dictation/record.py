#!/usr/bin/env python3
"""Record the default microphone for dictation.

Writes 16 kHz mono s16 WAV (what speech models expect) to the given path and
prints the live input level to stdout, one line per ~32 ms chunk:

    level 0.42

The level is RMS in dBFS mapped to 0..1 above an adaptive noise floor, so a
quiet room sits near 0 and normal speech swings through the whole range.
On SIGTERM/SIGINT the WAV is finalized and `saved <path> <seconds>` is printed.
"""

import array
import math
import os
import signal
import subprocess
import sys
import wave

RATE = 16000
CHUNK_SAMPLES = 512  # 32 ms
SPEECH_RANGE_DB = 42.0  # dB above the noise floor that maps to level 1.0
FLOOR_MARGIN_DB = 8.0  # ignore anything this close to the floor
FLOOR_RISE_DB = 0.03  # per chunk (~1 dB/s); floor follows quieter input immediately
DIGITAL_SILENCE_DB = -80.0  # stream start-up zeros, not the room


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: record.py OUTPUT.wav", file=sys.stderr)
        return 2
    out_path = sys.argv[1]
    os.umask(0o077)  # recordings are private
    os.makedirs(os.path.dirname(out_path) or ".", exist_ok=True)

    rec = subprocess.Popen(
        [
            "pw-record",
            "--rate", str(RATE),
            "--channels", "1",
            "--format", "s16",
            "--media-role", "Communication",
            "-P", "{ node.description = \"Dictation\" application.name = \"Dictation\" }",
            "--raw", "-",
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
    )

    stopping = False

    def stop(_signum, _frame):
        nonlocal stopping
        stopping = True
        if rec.poll() is None:
            rec.terminate()

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)

    wav = wave.open(out_path, "wb")
    wav.setnchannels(1)
    wav.setsampwidth(2)
    wav.setframerate(RATE)

    floor_db = -60.0
    frames = 0
    chunk_bytes = CHUNK_SAMPLES * 2
    assert rec.stdout is not None
    while True:
        try:
            data = rec.stdout.read(chunk_bytes)
        except InterruptedError:
            continue
        if not data:
            break
        if len(data) % 2:
            data = data[:-1]
        wav.writeframes(data)
        samples = array.array("h", data)
        frames += len(samples)
        if not samples:
            continue

        rms = math.sqrt(sum(s * s for s in samples) / len(samples))
        db = 20 * math.log10(max(rms, 1.0) / 32768)
        if db > DIGITAL_SILENCE_DB:
            floor_db = min(db, floor_db + FLOOR_RISE_DB)
        level = (db - floor_db - FLOOR_MARGIN_DB) / SPEECH_RANGE_DB
        level = max(0.0, min(1.0, level))
        print(f"level {level:.3f}", flush=True)

    wav.close()
    rec.wait()
    if frames == 0:
        print("error no audio captured", flush=True)
        return 1
    print(f"saved {out_path} {frames / RATE:.2f}", flush=True)
    return 0 if stopping or rec.returncode == 0 else rec.returncode


if __name__ == "__main__":
    sys.exit(main())
