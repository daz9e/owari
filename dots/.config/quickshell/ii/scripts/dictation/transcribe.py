#!/usr/bin/env python3
"""Transcribe a dictation recording with a local onnx-asr model.

    transcribe.py [--model NAME] [--quantization Q] AUDIO.wav

Reads the 16 kHz mono s16 WAV written by record.py and prints the recognized
text to stdout. Runs on the CPU via ONNX Runtime; GigaAM v4 handles Russian
and English at ~40-50x realtime on an M4.

Models live in the Hugging Face cache (~/.cache/huggingface). The first
attempt is offline so no network round-trip is made per phrase; on a cache
miss the script re-runs itself online once to download the model.
"""

import argparse
import os
import sys
import wave

OFFLINE_ENV = "HF_HUB_OFFLINE"
RETRY_ENV = "DICTATION_TRANSCRIBE_ONLINE"
SAMPLE_RATE = 16000
# GigaAM v4 takes up to ~400 s in one pass (config max_audio_samples) and is
# more accurate on whole recordings; only split longer ones on pauses (VAD).
VAD_THRESHOLD_SECONDS = 380.0

if RETRY_ENV not in os.environ:
    os.environ[OFFLINE_ENV] = "1"

import numpy as np  # noqa: E402
import onnxruntime  # noqa: E402

onnxruntime.set_default_logger_severity(3)  # errors only, no device probing noise

import onnx_asr  # noqa: E402


def read_wav(path: str) -> np.ndarray:
    with wave.open(path, "rb") as w:
        if w.getsampwidth() != 2 or w.getnchannels() != 1 or w.getframerate() != SAMPLE_RATE:
            raise SystemExit(f"expected 16 kHz mono s16 WAV, got {w.getframerate()} Hz, "
                             f"{w.getnchannels()} ch, {8 * w.getsampwidth()} bit")
        data = w.readframes(w.getnframes())
    return np.frombuffer(data, dtype="<i2").astype(np.float32) / 32768.0


def load(model_name: str, quantization: str):
    model = onnx_asr.load_model(model_name, quantization=quantization or None)
    return model


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--model", default="gigaam-v4-e2e-ctc")
    parser.add_argument("--quantization", default="int8")
    parser.add_argument("audio")
    args = parser.parse_args()

    audio = read_wav(args.audio)
    if audio.size == 0:
        return 0

    try:
        model = load(args.model, args.quantization)
        vad = onnx_asr.load_vad("silero") if audio.size / SAMPLE_RATE > VAD_THRESHOLD_SECONDS else None
    except Exception as e:  # cache miss while offline
        if RETRY_ENV in os.environ:
            raise
        print(f"model not cached ({e.__class__.__name__}), downloading {args.model}", file=sys.stderr)
        env = dict(os.environ, **{RETRY_ENV: "1"})
        env.pop(OFFLINE_ENV, None)
        os.execve(sys.executable, [sys.executable, *sys.argv], env)

    if vad is not None:
        segments = model.with_vad(vad).recognize(audio, sample_rate=SAMPLE_RATE)
        text = " ".join(s.text.strip() for s in segments if s.text.strip())
    else:
        text = model.recognize(audio, sample_rate=SAMPLE_RATE)
    print(text.strip())
    return 0


if __name__ == "__main__":
    sys.exit(main())
