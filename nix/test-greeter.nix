# Boots a VM and logs in through the real greetd: wrong password, then the right
# one, into a session picked with the keyboard.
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
  mkSession = id: name: pkgs.writeTextFile {
    name = "${id}-session";
    destination = "/share/wayland-sessions/${id}.desktop";
    text = ''
      [Desktop Entry]
      Name=${name}
      Exec=sh -c "id -un > /tmp/session-user; echo ${id} \\$XDG_CURRENT_DESKTOP > /tmp/session-id; exec sleep infinity" %U
      Type=Application
      DesktopNames=${id};test;
    '';
    derivationArgs.passthru.providedSessions = [ id ];
  };
in
pkgs.testers.runNixOSTest {
  name = "owari-greeter";
  nodes.machine = { pkgs, ... }: {
    imports = [ systemModule ];
    owari.username = "alice";
    owari.greeter = {
      enable = true;
      niriPackage = nestedNiri;
      niriExtraConfig = ''
        binds {
            Mod+P { spawn "sh" "-c" "busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager CanPowerOff > /tmp/can-power-off"; }
        }
      '';
    };
    services.displayManager = {
      sessionPackages = [ (mkSession "first" "A first session") (mkSession "second" "B second session") ];
      defaultSession = "first";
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
    machine.send_key("down")
    machine.sleep(1)
    machine.screenshot("3-sessions")
    machine.send_chars("secret\n")
    machine.wait_until_succeeds("grep -x alice /tmp/session-user", timeout=60)
    machine.wait_until_fails("pgrep -u greeter -f greeter.qml", timeout=20)
    machine.succeed("grep -x alice /var/lib/owari-greeter/greeter/last-user")

    machine.succeed("grep -Fx 'second second:test' /tmp/session-id")
    machine.succeed("grep -F '\"alice\":\"second\"' /var/lib/owari-greeter/greeter/last-sessions.json")

    # Theme sync
    machine.succeed(
        "su alice -c 'mkdir -p ~/.config/owari ~/.local/state/quickshell/user/generated; "
        "magick -size 64x64 xc:orange ~/wall.png; "
        "echo \"{\\\"primary_container\\\":\\\"#7a3e00\\\",\\\"on_primary_container\\\":\\\"#ffdcc4\\\"}\" > ~/.local/state/quickshell/user/generated/colors.json; "
        "echo \"{\\\"background\\\":{\\\"wallpaperPath\\\":\\\"/home/alice/wall.png\\\"},\\\"secret\\\":1}\" > ~/.config/owari/config.json'"
    )
    machine.wait_until_succeeds("test -s /var/lib/owari-greeter/theme/config/owari/config.json", timeout=20)
    machine.succeed("test -s /var/lib/owari-greeter/theme/wallpaper.jpg")
    machine.fail("grep -r secret /var/lib/owari-greeter/theme/config")

    # Log out: the greeter comes back with the synced theme
    machine.succeed("pkill -u alice -x sleep")
    machine.wait_until_succeeds("pgrep -u greeter -f greeter.qml", timeout=60)
    machine.sleep(12)
    machine.screenshot("4-themed")

    # The session is remembered
    machine.succeed("rm /tmp/session-id")
    machine.send_chars("secret\n")
    machine.wait_until_succeeds("grep -Fx 'second second:test' /tmp/session-id", timeout=60)
    print(machine.succeed("journalctl -b _UID=$(id -u greeter) --no-pager | tail -60"))
  '';
}
