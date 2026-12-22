# Login screen for greetd, drawn by the end4 shell inside a minimal niri.
{ config, lib, pkgs, ... }:
let
  cfg = config.end4.greeter;
  username = config.end4.username;
  stateDir = "/var/lib/end4-greeter";

  niri = lib.getExe' cfg.niriPackage "niri";
  quickshellEnd4 = pkgs.callPackage ./quickshell.nix { };
  shellDir = "${../dots/.config/quickshell}/ii";

  # When the greeter exits, for whatever reason, niri has to go too: greetd then
  # starts the session, or brings the greeter back if it crashed.
  runGreeter = pkgs.writeShellScript "end4-greeter-ui" ''
    ${lib.getExe quickshellEnd4} -p ${shellDir}/greeter.qml
    exec ${niri} msg action quit --skip-confirmation
  '';

  niriConfigFile = pkgs.writeText "end4-greeter-niri.kdl" ''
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
    include "${pkgs.writeText "end4-greeter-niri-extra.kdl" cfg.niriExtraConfig}"
  '';

  # Fail the build, not the login, on a mistake in the config
  niriConfig = pkgs.runCommand "end4-greeter-niri-checked.kdl" { } ''
    export XDG_RUNTIME_DIR=$TMPDIR
    ${niri} validate -c ${niriConfigFile}
    cp ${niriConfigFile} $out
  '';

  greeterSession = pkgs.writeShellScript "end4-greeter-session" ''
    export HOME=${stateDir}/greeter
    export XDG_CACHE_HOME=$HOME/cache
    export XDG_DATA_HOME=$HOME/data
    export XDG_CONFIG_HOME=${stateDir}/theme/config
    export XDG_STATE_HOME=${stateDir}/theme/state
    export END4_GREETER_LAST_USER=$HOME/last-user
    # greetd joins the arguments with spaces and runs them in a shell
    export END4_GREETER_SESSION=${lib.escapeShellArg (builtins.toJSON (map lib.escapeShellArg cfg.sessionCommand))}
    export END4_XKB_BASE_LST=${pkgs.xkeyboard_config}/share/X11/xkb/rules/base.lst
    # greetd would send the output to the tty; read it with: journalctl -t end4-greeter
    exec ${pkgs.systemd}/bin/systemd-cat -t end4-greeter ${niri} -c ${niriConfig} -- ${runGreeter}
  '';

  # The greeter user cannot read the home directory, so the few things it needs
  # are copied out: colors, the wallpaper and the clock and font settings.
  syncTheme = pkgs.writeShellApplication {
    name = "end4-greeter-sync";
    runtimeInputs = with pkgs; [ coreutils jq imagemagick ];
    text = ''
      umask 022
      config="''${XDG_CONFIG_HOME:-$HOME/.config}/illogical-impulse/config.json"
      colors="''${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/user/generated/colors.json"
      out=${stateDir}/theme

      mkdir -p "$out/config/illogical-impulse" "$out/state/quickshell/user/generated"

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
      }' "$config" > "$out/config/illogical-impulse/config.json.tmp"
      mv "$out/config/illogical-impulse/config.json"{.tmp,}
    '';
  };
in
{
  options.end4.greeter = {
    enable = lib.mkEnableOption "the end4 login screen (greetd)";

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

    systemd.tmpfiles.settings."10-end4-greeter" = {
      ${stateDir}.d = { user = "root"; group = "root"; mode = "0755"; };
      "${stateDir}/greeter".d = { user = "greeter"; group = "greeter"; mode = "0700"; };
    } // lib.optionalAttrs (username != null) {
      "${stateDir}/theme".d = { user = username; group = "root"; mode = "0755"; };
    };

    # Keep the login screen in sync with the wallpaper and colors of the user
    systemd.user = lib.mkIf (username != null) {
      services.end4-greeter-sync = {
        description = "Copy the end4 theme for the login screen";
        wantedBy = [ "default.target" ];
        unitConfig.ConditionUser = username;
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe syncTheme;
        };
      };
      paths.end4-greeter-sync = {
        description = "Watch the end4 theme for the login screen";
        wantedBy = [ "default.target" ];
        unitConfig.ConditionUser = username;
        pathConfig.PathChanged = [
          "%S/quickshell/user/generated/colors.json"
          "%E/illogical-impulse/config.json"
        ];
      };
    };
  };
}
