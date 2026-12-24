{ lib, stdenvNoCC, fetchurl, imagemagick, jq, librsvg }:
# Monochrome logos of apps and command line tools, shown by the bar.
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "owari-app-icons";
  version = "16.41.0";

  src = fetchurl {
    url = "https://registry.npmjs.org/simple-icons/-/simple-icons-${finalAttrs.version}.tgz";
    hash = "sha512-29nOUWjDlGmcPn2IOPbYRsvDDPnQgtI3WHv2Fm/BD4eVe8rtdf+h07v4rAEco0B/jx9H3vsFjPbKZzrbzs/xbQ==";
  };

  nativeBuildInputs = [ imagemagick jq librsvg ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp icons/*.svg "$out/"

    # How much of its square each logo fills, from 0 to 1. The shell uses it to
    # draw solid logos smaller than thin ones, so that they look the same size.
    printf '%s\n' icons/*.svg | xargs -P "$NIX_BUILD_CORES" -I{} sh -c '
      ink=$(rsvg-convert --width 48 --height 48 "$1" | magick png:- -alpha extract -format "%[fx:mean]" info:)
      echo "$(basename "$1" .svg) $ink"
    ' sh {} | sort | jq --raw-input --null-input \
      '[inputs / " " | { (.[0]): (.[1] | tonumber * 100 | round / 100) }] | add' > "$out/coverage.json"

    runHook postInstall
  '';

  meta = {
    description = "Simple Icons, the monochrome logos used by the Owari shell";
    homepage = "https://simpleicons.org";
    license = lib.licenses.cc0;
    platforms = lib.platforms.all;
  };
})
