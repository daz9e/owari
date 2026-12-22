{ pkgs }:
let
  py = pkgs.python3.withPackages (ps: with ps; [
    pillow
    numpy
    opencv4
    psutil
    materialyoucolor
    libsass
    setproctitle
    click
    loguru
    tqdm
    google-auth
    requests
    setuptools-scm
    wheel
    pygobject3
  ]);
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "owari-python-env";
  version = "1";

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin"
    cat > "$out/bin/activate" <<'EOF'
# Minimal "venv" shim for the Owari scripts (sourced, not executed).
export PATH="${py}/bin:$PATH"
export PYTHONHOME=
export GI_TYPELIB_PATH="${pkgs.gnome-desktop}/lib/girepository-1.0:${pkgs.glib}/lib/girepository-1.0:''${GI_TYPELIB_PATH:-}"
deactivate() { :; }
EOF
    chmod +x "$out/bin/activate"
    # Helper symlinks with non-conflicting names (the real python comes from
    # the session-wide python3 package via PATH after sourcing activate).
    ln -sf "${py}/bin/python3" "$out/bin/python3-owari"
    runHook postInstall
  '';

  meta.description = "Python environment used by the Owari shell helper scripts";
}
