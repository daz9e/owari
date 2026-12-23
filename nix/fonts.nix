{ pkgs }:
let
  installFont = { pname, version, src, fontFile }:
    pkgs.stdenvNoCC.mkDerivation {
      inherit pname version src;
      dontUnpack = true;
      dontBuild = true;
      installPhase = ''
        runHook preInstall
        install -Dm644 "$src" "$out/share/fonts/truetype/${fontFile}"
        runHook postInstall
      '';
    };

  google-sans-flex = pkgs.stdenvNoCC.mkDerivation {
    pname = "google-sans-flex";
    version = "251aa5a";
    src = pkgs.fetchFromGitHub {
      owner = "daz9e";
      repo = "google-sans-flex";
      rev = "251aa5abd30496368f634e54ce2a508fe5a2fdfa";
      hash = "sha256-HMAS0L/Tsqyl1xI16cyIzg9LEb6Dyq91JY4wqFQV9Vs=";
    };
    dontBuild = true;
    installPhase = ''
      runHook preInstall
      install -Dm644 GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf \
        "$out/share/fonts/truetype/google-sans-flex/GoogleSansFlex-VariableFont.ttf"
      runHook postInstall
    '';
  };
in {
  inherit google-sans-flex;

  space-grotesk = installFont {
    pname = "space-grotesk";
    version = "google-fonts";
    src = pkgs.fetchurl {
      url = "https://raw.githubusercontent.com/google/fonts/00a38a53f92aef923b9353f40128e8f4552ddae4/ofl/spacegrotesk/SpaceGrotesk%5Bwght%5D.ttf";
      hash = "sha256-rK1t4fyTQ29cDx9BN3Ue8E8a6jBj5wNlNZcP/PvXn3I=";
    };
    fontFile = "SpaceGrotesk[wght].ttf";
  };

  readex-pro = installFont {
    pname = "readex-pro";
    version = "google-fonts";
    src = pkgs.fetchurl {
      url = "https://raw.githubusercontent.com/google/fonts/edd5662b010dc0319ce8e9b02970fed8d85cd129/ofl/readexpro/ReadexPro%5BHEXP%2Cwght%5D.ttf";
      hash = "sha256-Jou6fh6POxTXmLP7DkDrqj/DkwjJrAAg4vr23xgcww4=";
    };
    fontFile = "ReadexPro[HEXP,wght].ttf";
  };
}
