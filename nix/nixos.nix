{ config, lib, pkgs, options, ... }:
let
  owariFonts = import ./fonts.nix { inherit pkgs; };
  cfg = config.owari;
in
{
  imports = [ ./greeter.nix ];

  options.owari.username = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    description = "User that gets the groups needed by ydotool/OSK, brightness and input (and home-manager in the full module).";
  };

  config = lib.mkMerge [
    (lib.mkIf (cfg.username != null) {
      users.users.${cfg.username}.extraGroups = [ "uinput" "ydotool" "video" "input" "networkmanager" ];
    })
    {
      # Niri session + portals + systemd integration
      programs.niri = {
        enable = true;
        useNautilus = false;
      };

      hardware.graphics.enable = lib.mkDefault true;
      hardware.uinput.enable = lib.mkDefault true;
      programs.ydotool.enable = lib.mkDefault true;

      security.polkit.enable = true;
      services.dbus.enable = lib.mkDefault true;
      services.gnome.gnome-keyring.enable = lib.mkDefault true;
      services.upower.enable = lib.mkDefault true;
      # Trash, removable drives and network locations in Nautilus.
      services.gvfs.enable = lib.mkDefault true;
      # Other packages (e.g. kitty) also claim directories, so pick explicitly.
      # A user's own mimeapps.list still takes precedence.
      xdg.mime.defaultApplications."inode/directory" = lib.mkDefault "org.gnome.Nautilus.desktop";
      services.power-profiles-daemon.enable = lib.mkDefault true;
      services.pipewire = {
        enable = lib.mkDefault true;
        alsa.enable = lib.mkDefault true;
        pulse.enable = lib.mkDefault true;
      };
      networking.hostName = lib.mkDefault "owari";
      networking.networkmanager.enable = lib.mkDefault true;
      hardware.bluetooth.enable = lib.mkDefault true;
      services.accounts-daemon.enable = lib.mkDefault true;
      programs.dconf.enable = lib.mkDefault true;
      programs.kdeconnect.enable = lib.mkDefault false;

      xdg.portal.extraPortals = with pkgs; [
        xdg-desktop-portal-gtk
      ];

      fonts = {
        enableDefaultPackages = lib.mkDefault true;
        packages = with pkgs; [
          material-symbols
          rubik
          nerd-fonts.jetbrains-mono
          twemoji-color-font
          owariFonts.google-sans-flex
          owariFonts.space-grotesk
          owariFonts.readex-pro
          noto-fonts
          noto-fonts-cjk-sans
          noto-fonts-color-emoji
        ];
        fontconfig.enable = lib.mkDefault true;
      };

      environment.systemPackages = with pkgs; [
        niri
        xwayland-satellite
        bibata-cursors
        kdePackages.breeze-icons
        xdg-desktop-portal
        xdg-desktop-portal-gnome
        xdg-desktop-portal-gtk
        gnome-keyring
        kdePackages.polkit-kde-agent-1
      ];

      environment.sessionVariables = {
        XCURSOR_THEME = lib.mkDefault "Bibata-Modern-Classic";
        XCURSOR_SIZE = lib.mkDefault "24";
        NIXOS_OZONE_WL = lib.mkDefault "1";
        QT_QPA_PLATFORMTHEME = lib.mkDefault "kde";
      };

      # Optional GeoClue demo agent for the weather widget.
      services.geoclue2 = lib.mkIf (options ? services.geoclue2) {
        enable = lib.mkDefault true;
        enableDemoAgent = lib.mkDefault true;
      };

      # Keyboard layout defaults (niri gets it from localed unless configured).
      services.xserver.xkb.layout = lib.mkDefault "us";
      console.keyMap = lib.mkDefault "us";
    }
  ];
}
