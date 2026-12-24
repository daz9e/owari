{ config, lib, pkgs, ... }:
let
  owariFonts = import ./fonts.nix { inherit pkgs; };
  quickshellOwari = pkgs.callPackage ./quickshell.nix { };
  pythonEnv = pkgs.callPackage ./python-env.nix { };
  appIcons = pkgs.callPackage ./app-icons.nix { };

  dotsConfig = ../dots/.config;
  dotsData = ../dots/.local/share;

  # Environment shared between login sessions and systemd user units so
  # niri-spawned programs and user services see the same setup.
  sessionEnv = {
    OWARI_VIRTUAL_ENV = "${pythonEnv}";
    GSETTINGS_SCHEMA_DIR = "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}/glib-2.0/schemas";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
    QT_QPA_PLATFORM = "wayland;xcb";
    QT_QPA_PLATFORMTHEME = "kde";
    XDG_MENU_PREFIX = "plasma-";
    NIXOS_OZONE_WL = "1";
  };
in
{
  imports = [ ./dictation.nix ];

  programs.home-manager.enable = lib.mkDefault true;

  home.stateVersion = lib.mkDefault "25.11";

  home.sessionVariables = sessionEnv;
  systemd.user.sessionVariables = sessionEnv;

  xdg.userDirs = {
    enable = true;
    setSessionVariables = true;
  };

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      gtk-theme = "adw-gtk3-dark";
    };
  };

  home.pointerCursor = {
    enable = true;
    name = "Bibata-Modern-Classic";
    package = pkgs.bibata-cursors;
    size = 24;
    gtk.enable = true;
  };

  gtk = {
    enable = true;
    theme.name = lib.mkDefault "adw-gtk3-dark";
    iconTheme.name = lib.mkDefault "breeze-dark";
    font.name = lib.mkDefault "Google Sans Flex";
    font.size = lib.mkDefault 11;
    gtk4.theme = null;
  };

  qt = {
    enable = true;
    platformTheme.name = lib.mkDefault "kde";
  };

  home.packages = with pkgs; [
    # Custom packages
    quickshellOwari
    pythonEnv
    owariFonts.google-sans-flex
    owariFonts.space-grotesk
    owariFonts.readex-pro

    # Shell / desktop basics
    niri
    xwayland-satellite
    foot
    kitty
    matugen
    kde-material-you-colors
    fish
    starship
    fastfetch
    eza
    fuzzel
    wlogout
    swaylock
    swayidle
    gammastep
    wl-clipboard
    cliphist
    wtype
    ydotool
    grim
    slurp
    swappy
    wf-recorder
    mpvpaper
    ffmpeg
    imagemagick
    tesseract
    libnotify
    inetutils
    dbus
    dconf
    gsettings-desktop-schemas
    glib
    xdg-user-dirs
    xdg-utils
    procps
    lm_sensors
    pciutils
    usbutils

    # Audio / media / hardware
    pipewire
    wireplumber
    lxqt.pavucontrol-qt
    libdbusmenu-gtk3
    playerctl
    cava
    libcava
    brightnessctl
    ddcutil
    upower
    (geoclue2.override { withDemoAgent = true; })
    easyeffects
    songrec
    translate-shell
    libqalculate
    bluez

    # Network / authentication / KDE integration
    networkmanager
    gnome-keyring
    libsecret
    kdePackages.polkit-kde-agent-1
    nautilus
    blueman
    networkmanagerapplet
    btop
    kdePackages.kconfig
    kdePackages.kdialog
    kdePackages.plasma-integration
    kdePackages.qqc2-desktop-style
    kdePackages.breeze
    kdePackages.breeze-icons

    # Themes / fonts / cursors
    adw-gtk3
    darkly
    bibata-cursors
    material-symbols
    rubik
    nerd-fonts.jetbrains-mono
    twemoji-color-font
    fontconfig

    # CLI tools
    bc
    coreutils
    curl
    wget
    ripgrep
    jq
    yq-go
    rsync
    python3
    uv
    gtk4
    libadwaita
    libsoup_3
    libportal-gtk4
    gobject-introspection
    cmake
    pkg-config
  ];

  # Dotfiles (read-only store symlinks). Files that are modified at runtime
  # (quickshell config, matugen output, niri colors) deliberately stay writable
  # in $XDG_CONFIG_HOME / $XDG_STATE_HOME.
  xdg.configFile = {
    "chrome-flags.conf".source = dotsConfig + "/chrome-flags.conf";
    "code-flags.conf".source = dotsConfig + "/code-flags.conf";
    "darklyrc".source = dotsConfig + "/darklyrc";
    "dolphinrc".source = dotsConfig + "/dolphinrc";
    "fastfetch/config.jsonc".source = dotsConfig + "/fastfetch/config.jsonc";
    "fish/config.fish".source = dotsConfig + "/fish/config.fish";
    "fish/auto-niri.fish".source = dotsConfig + "/fish/auto-niri.fish";
    "fontconfig/fonts.conf".source = dotsConfig + "/fontconfig/fonts.conf";
    "foot".source = dotsConfig + "/foot";
    "fuzzel/fuzzel.ini".source = dotsConfig + "/fuzzel/fuzzel.ini";
    "kde-material-you-colors".source = dotsConfig + "/kde-material-you-colors";
    "kdeglobals".source = dotsConfig + "/kdeglobals";
    "kitty".source = dotsConfig + "/kitty";
    "konsolerc".source = dotsConfig + "/konsolerc";
    "Kvantum".source = dotsConfig + "/Kvantum";
    "matugen".source = dotsConfig + "/matugen";
    "mpv".source = dotsConfig + "/mpv";
    "quickshell".source = dotsConfig + "/quickshell";
    "starship.toml".source = dotsConfig + "/starship.toml";
    "thorium-flags.conf".source = dotsConfig + "/thorium-flags.conf";
    "wlogout".source = dotsConfig + "/wlogout";
    "xdg-desktop-portal/niri-portals.conf".source = dotsConfig + "/xdg-desktop-portal/niri-portals.conf";
    "zshrc.d".source = dotsConfig + "/zshrc.d";

    "niri/config.kdl".source = dotsConfig + "/niri/config.kdl";
    "niri/binds.kdl".source = dotsConfig + "/niri/binds.kdl";
    "niri/swayidle.conf".source = dotsConfig + "/niri/swayidle.conf";
    "niri/scripts".source = dotsConfig + "/niri/scripts";

    "swaylock/config".source = ../dots-extra/swaylock/config;
  };

  # The *-venv.sh scripts fall back to this path when OWARI_VIRTUAL_ENV
  # is unset (e.g. qs started outside the systemd user environment).
  xdg.stateFile."quickshell/.venv".source = pythonEnv;

  xdg.dataFile = {
    "owari/app-icons".source = appIcons;
    "icons/owari.svg".source = dotsData + "/icons/owari.svg";
    "konsole/Profile 1.profile".source = dotsData + "/konsole/Profile 1.profile";
    "kxmlgui5/konsole/sessionui.rc".source = dotsData + "/kxmlgui5/konsole/sessionui.rc";
  };

  # Seed the generated niri colors file once; matugen overwrites it in place
  # afterwards (so it must not be a store symlink).
  home.activation.owariNiriColors = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run mkdir -p "$HOME/Desktop" "$HOME/Documents" "$HOME/Downloads" "$HOME/Music" "$HOME/Pictures" "$HOME/Public" "$HOME/Templates" "$HOME/Videos" "$HOME/Projects"
    if [ ! -e "${config.xdg.configHome}/niri/custom.kdl" ]; then
      run install -Dm644 ${dotsConfig + "/niri/custom.kdl"} "${config.xdg.configHome}/niri/custom.kdl"
    fi
    if [ ! -e "${config.xdg.configHome}/niri/colors.kdl" ]; then
      run install -Dm644 ${dotsConfig + "/niri/colors.kdl"} "${config.xdg.configHome}/niri/colors.kdl"
    fi
    if [ ! -e "${config.xdg.configHome}/fuzzel/fuzzel_theme.ini" ]; then
      run install -Dm644 ${dotsConfig + "/fuzzel/fuzzel_theme.ini"} "${config.xdg.configHome}/fuzzel/fuzzel_theme.ini"
    fi
  '';
}
