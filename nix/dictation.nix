{ config, lib, pkgs, ... }:
let
  cfg = config.end4.dictation;
  dictationPython = pkgs.callPackage ./dictation-env.nix { };
  env.ILLOGICAL_IMPULSE_DICTATION_PYTHON = "${dictationPython}/bin/python3";
in
{
  options.end4.dictation.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = ''
      Local voice dictation in the shell: speech recognition with GigaAM v4 on
      ONNX Runtime (CPU). Adds ~770 MiB of Python/ONNX Runtime to the closure;
      the model itself (~250 MB) is downloaded to ~/.cache/huggingface on first use.
    '';
  };

  config = lib.mkIf cfg.enable {
    # Read by services/Dictation.qml to run scripts/dictation/transcribe.py
    home.sessionVariables = env;
    systemd.user.sessionVariables = env;
  };
}
