{ pkgs, lib, quickshell ? pkgs.quickshell }:
let
  qtQmlDeps = with pkgs; [
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qt5compat
    qt6.qtwayland
    qt6.qtsvg
    qt6.qtmultimedia
    qt6.qtpositioning
    qt6.qtquicktimeline
    qt6.qtsensors
    qt6.qttools
    qt6.qttranslations
    qt6.qtvirtualkeyboard
    qt6.qtimageformats
    qt6.qtlocation
    kdePackages.kirigami.unwrapped
    kdePackages.syntax-highlighting
    kdePackages.qqc2-desktop-style
  ];

  qmlImportPath = lib.makeSearchPath "lib/qt-6/qml" (qtQmlDeps ++ [ quickshell ]);
  qtPluginPath = lib.makeSearchPath "lib/qt-6/plugins" (with pkgs; [
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtwayland
    qt6.qtimageformats
    qt6.qtmultimedia
    qt6.qtsvg
  ]);
  libraryPath = lib.makeLibraryPath (qtQmlDeps ++ (with pkgs; [
    libglvnd
    mesa
    libdrm
    wayland
  ]));
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "quickshell-end4";
  version = quickshell.version;

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = [ pkgs.makeWrapper ];

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin"
    makeWrapper ${quickshell}/bin/qs "$out/bin/qs" \
      --prefix QML_IMPORT_PATH : "${qmlImportPath}" \
      --prefix QT_PLUGIN_PATH : "${qtPluginPath}" \
      --prefix LD_LIBRARY_PATH : "${libraryPath}" \
      --prefix XDG_DATA_DIRS : "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}" \
      --suffix PATH : "${lib.makeBinPath [ pkgs.coreutils pkgs.bash ]}"
    runHook postInstall
  '';

  meta = {
    description = "Quickshell wrapped with the Qt/QML dependencies used by the end4 (ii) shell";
    license = lib.licenses.gpl3Only;
    mainProgram = "qs";
  };
}
