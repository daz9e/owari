{ pkgs }:
let
  # GigaAM v4 needs onnx-asr >= 0.13; nixpkgs ships 0.12 (v2/v3 only).
  onnx-asr = pkgs.python3Packages.onnx-asr.overridePythonAttrs (old: rec {
    version = "0.13.0";
    src = pkgs.fetchFromGitHub {
      owner = "istupakov";
      repo = "onnx-asr";
      tag = "v${version}";
      hash = "sha256-pu8u+MuuPaHZQDX/0mEe6rbNa7Tg6s+2RsYRi0UjmUs=";
    };
  });
in
# Python for scripts/dictation/transcribe.py: local speech recognition on the
# CPU. Models are downloaded from Hugging Face by scripts/dictation/models.py
# into the user's data folder, not into the store.
pkgs.python3.withPackages (ps: [
  onnx-asr
  ps.onnxruntime
  ps.numpy
  ps.huggingface-hub
])
