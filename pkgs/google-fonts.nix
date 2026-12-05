{ pkgs }:

let
  fetch =
    dir: files:
    pkgs.lib.mapAttrsToList (
      file: hash:
      pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/google/fonts/main/ofl/${dir}/${
          builtins.replaceStrings [ "[" "]" ] [ "%5B" "%5D" ] file
        }";
        name = builtins.replaceStrings [ "[" "]" ] [ "_" "_" ] file; # Store names can't hold brackets
        inherit hash;
      }
    ) files;
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "google-fonts-selected";
  version = "1";

  srcs =
    fetch "rajdhani" {
      "Rajdhani-Light.ttf" = "sha256-FA6fE69pU4FhxXgPz3+BWUwGmuqIfnv/1BeuHGQSE8M=";
      "Rajdhani-Regular.ttf" = "sha256-bh/CKKgxglGm5WlQLsV7rB5GVsWC+S9ZzOzEaI4Dm5g=";
      "Rajdhani-Medium.ttf" = "sha256-Ev99z+TCBuOHWsU7F2LqtX3movp/WobCa5e4jWWR6sI=";
      "Rajdhani-SemiBold.ttf" = "sha256-lLvSWhjKZlmZ/rBaU33p/SuGDc+3i76coAJwglvyNdo=";
      "Rajdhani-Bold.ttf" = "sha256-aRRw3TKGoU6Wd5QNC/dXlheYQbpSFcvaGiyJEKMiav0=";
    }
    ++ fetch "exo2" {
      "Exo2[wght].ttf" = "sha256-IFpEhnaiWG+cV8JfPVxYyo235s9e33UGeDoBDG/iv7U=";
      "Exo2-Italic[wght].ttf" = "sha256-utVozqntI9auSupBrT93R3UpUqq92F1/AUdK85KiGzI=";
    };

  dontUnpack = true;
  installPhase = ''
    runHook preInstall
    for src in $srcs; do
      install -Dm644 $src $out/share/fonts/truetype/$(stripHash $src)
    done
    runHook postInstall
  '';

  meta.license = pkgs.lib.licenses.ofl;
}
