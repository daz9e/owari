# Boots a VM and logs in through the real greetd: wrong password, then the right one.
{ pkgs, systemModule }:
let
  # niri refuses to drive a display without a GPU, but it can run nested in cage.
  nestedNiri = pkgs.writeShellScriptBin "niri" ''
    case "$1" in
      msg|validate) exec ${pkgs.niri}/bin/niri "$@" ;;
    esac
    export WLR_RENDERER_ALLOW_SOFTWARE=1 WLR_LIBINPUT_NO_DEVICES=1
    exec ${pkgs.cage}/bin/cage -- ${pkgs.niri}/bin/niri "$@"
  '';
in
pkgs.testers.runNixOSTest {
  name = "end4-greeter";
  nodes.machine = { pkgs, ... }: {
    imports = [ systemModule ];
    end4.username = "alice";
    end4.greeter = {
      enable = true;
      niriPackage = nestedNiri;
      sessionCommand = [ "sh" "-c" "id -un > /tmp/session-user; exec sleep infinity" ];
      niriExtraConfig = ''
        binds {
            Mod+P { spawn "sh" "-c" "busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager CanPowerOff > /tmp/can-power-off"; }
        }
      '';
    };
    users.users.alice = { isNormalUser = true; password = "secret"; };
    users.users.bob = { isNormalUser = true; password = "hunter2"; };
    environment.systemPackages = [ pkgs.imagemagick ];
    services.xserver.xkb.layout = "us,ru";
    virtualisation = {
      memorySize = 4096;
      cores = 4;
    };
  };
  testScript = ''
    machine.wait_for_unit("greetd.service")
    machine.wait_until_succeeds("pgrep -u greeter -f greeter.qml", timeout=120)
    machine.sleep(15)
    machine.screenshot("1-idle")

    machine.send_key("alt-p")  # Mod is Alt in a nested niri
    machine.wait_until_succeeds("grep yes /tmp/can-power-off", timeout=20)

    machine.send_chars("wrong")
    machine.sleep(2)
    machine.screenshot("2-typing")
    machine.send_chars("\n")
    machine.wait_until_succeeds("journalctl -b | grep 'authentication failure'", timeout=20)
    machine.sleep(3)
    machine.screenshot("3-failed")
    machine.fail("test -e /tmp/session-user")

    machine.sleep(3)
    machine.send_chars("secret\n")
    machine.wait_until_succeeds("grep -x alice /tmp/session-user", timeout=60)
    machine.wait_until_fails("pgrep -u greeter -f greeter.qml", timeout=20)
    machine.succeed("grep -x alice /var/lib/end4-greeter/greeter/last-user")

    # Theme sync
    machine.succeed(
        "su alice -c 'mkdir -p ~/.config/illogical-impulse ~/.local/state/quickshell/user/generated; "
        "magick -size 64x64 xc:orange ~/wall.png; "
        "echo \"{\\\"primary_container\\\":\\\"#7a3e00\\\",\\\"on_primary_container\\\":\\\"#ffdcc4\\\"}\" > ~/.local/state/quickshell/user/generated/colors.json; "
        "echo \"{\\\"background\\\":{\\\"wallpaperPath\\\":\\\"/home/alice/wall.png\\\"},\\\"secret\\\":1}\" > ~/.config/illogical-impulse/config.json'"
    )
    machine.wait_until_succeeds("test -s /var/lib/end4-greeter/theme/config/illogical-impulse/config.json", timeout=20)
    machine.succeed("test -s /var/lib/end4-greeter/theme/wallpaper.jpg")
    machine.fail("grep -r secret /var/lib/end4-greeter/theme/config")

    # Log out: the greeter comes back with the synced theme
    machine.succeed("pkill -u alice -x sleep")
    machine.wait_until_succeeds("pgrep -u greeter -f greeter.qml", timeout=60)
    machine.sleep(12)
    machine.screenshot("4-themed")
    print(machine.succeed("journalctl -b _UID=$(id -u greeter) --no-pager | tail -60"))
  '';
}
