# Login screen for greetd, drawn by the Owari shell inside a minimal niri.
{ config, lib, pkgs, ... }:
let
  cfg = config.owari.greeter;
  username = config.owari.username;
  stateDir = "/var/lib/owari-greeter";

  niri = lib.getExe' cfg.niriPackage "niri";
  quickshellOwari = pkgs.callPackage ./quickshell.nix { };
  shellDir = "${../dots/.config/quickshell}/owari";

  # When the greeter exits, for whatever reason, niri has to go too: greetd then
  # starts the session, or brings the greeter back if it crashed.
  runGreeter = pkgs.writeShellScript "owari-greeter-ui" ''
    ${lib.getExe quickshellOwari} -p ${shellDir}/greeter.qml
    exec ${niri} msg action quit --skip-confirmation
  '';

  niriConfigFile = pkgs.writeText "owari-greeter-niri.kdl" ''
    // No xkb section: niri uses the system layout (services.xserver.xkb).
    input {
        keyboard {
            numlock
        }
        touchpad {
            tap
        }
    }
    cursor {
        xcursor-theme "Bibata-Modern-Classic"
        xcursor-size 24
    }
    layout {
        background-color "#000000"
    }
    hotkey-overlay {
        skip-at-startup
    }
    binds {
        Mod+Space { switch-layout "next"; }
    }
    include "${pkgs.writeText "owari-greeter-niri-extra.kdl" cfg.niriExtraConfig}"
  '';

  # Fail the build, not the login, on a mistake in the config
  niriConfig = pkgs.runCommand "owari-greeter-niri-checked.kdl" { } ''
    export XDG_RUNTIME_DIR=$TMPDIR
    ${niri} validate -c ${niriConfigFile}
    cp ${niriConfigFile} $out
  '';

  greeterSession = pkgs.writeShellScript "owari-greeter-session" ''
    export HOME=${stateDir}/greeter
    export XDG_CACHE_HOME=$HOME/cache
    export XDG_DATA_HOME=$HOME/data
    export XDG_CONFIG_HOME=${stateDir}/theme/config
    export XDG_STATE_HOME=${stateDir}/theme/state
    export OWARI_GREETER_LAST_USER=$HOME/last-user
    # greetd joins the arguments with spaces and runs them in a shell
    export OWARI_GREETER_SESSION=${lib.escapeShellArg (builtins.toJSON (map lib.escapeShellArg cfg.sessionCommand))}
    export OWARI_XKB_BASE_LST=${pkgs.xkeyboard_config}/share/X11/xkb/rules/base.lst
    # greetd would send the output to the tty; read it with: journalctl -t owari-greeter
    exec ${pkgs.systemd}/bin/systemd-cat -t owari-greeter ${niri} -c ${niriConfig} -- ${runGreeter}
  '';

  # The greeter user cannot read the home directory, so the few things it needs
  # are copied out: colors, the wallpaper and the clock and font settings.
  syncTheme = pkgs.writeShellApplication {
    name = "owari-greeter-sync";
    runtimeInputs = with pkgs; [ coreutils jq imagemagick ];
    text = ''
      umask 022
      config="''${XDG_CONFIG_HOME:-$HOME/.config}/owari/config.json"
      colors="''${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/user/generated/colors.json"
      out=${stateDir}/theme

      mkdir -p "$out/config/owari" "$out/state/quickshell/user/generated"

      if [ -r "$colors" ]; then
        cp "$colors" "$out/state/quickshell/user/generated/colors.json.tmp"
        mv "$out/state/quickshell/user/generated/colors.json"{.tmp,}
      fi

      [ -r "$config" ] || exit 0
      wallpaper=$(jq -r '.background | if ((.wallpaperPath // "") | test("\\.(mp4|webm|mkv|avi|mov)$"))
        then .thumbnailPath else .wallpaperPath end // ""' "$config")
      if [ -r "$wallpaper" ] && magick "''${wallpaper}[0]" -resize '2560x2560>' "$out/wallpaper.tmp.jpg"; then
        mv "$out/wallpaper.tmp.jpg" "$out/wallpaper.jpg"
      fi

      # Only this subset: the full config may hold private settings
      jq --arg wallpaper "$out/wallpaper.jpg" '{
        appearance: { fonts: (.appearance.fonts // {}) },
        background: { wallpaperPath: $wallpaper },
        language: { ui: (.language.ui // "auto") },
        time: ((.time // {}) | with_entries(select(.key | test("ormat$"))))
      }' "$config" > "$out/config/owari/config.json.tmp"
      mv "$out/config/owari/config.json"{.tmp,}
    '';
  };
in
{
  options.owari.greeter = {
    enable = lib.mkEnableOption "the Owari login screen (greetd)";

    niriPackage = lib.mkOption {
      type = lib.types.package;
      default = config.programs.niri.package;
      defaultText = lib.literalExpression "config.programs.niri.package";
      description = "The niri package that displays the login screen.";
    };

    sessionCommand = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "niri-session" ];
      description = "Command started after a successful login.";
    };

    niriExtraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      example = ''
        output "eDP-1" {
            scale 1.5
        }
      '';
      description = "Extra niri configuration for the login screen, e.g. monitor outputs.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.greetd = {
      enable = true;
      settings.default_session.command = "${greeterSession}";
    };

    systemd.tmpfiles.settings."10-owari-greeter" = {
      ${stateDir}.d = { user = "root"; group = "root"; mode = "0755"; };
      "${stateDir}/greeter".d = { user = "greeter"; group = "greeter"; mode = "0700"; };
    } // lib.optionalAttrs (username != null) {
      "${stateDir}/theme".d = { user = username; group = "root"; mode = "0755"; };
    };

    # Keep the login screen in sync with the wallpaper and colors of the user
    systemd.user = lib.mkIf (username != null) {
      services.owari-greeter-sync = {
        description = "Copy the Owari theme for the login screen";
        wantedBy = [ "default.target" ];
        unitConfig.ConditionUser = username;
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe syncTheme;
        };
      };
      paths.owari-greeter-sync = {
        description = "Watch the Owari theme for the login screen";
        wantedBy = [ "default.target" ];
        unitConfig.ConditionUser = username;
        pathConfig.PathChanged = [
          "%S/quickshell/user/generated/colors.json"
          "%E/owari/config.json"
        ];
      };
    };
  };
}
