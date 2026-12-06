{ pkgs, ... }:

let
  googleFonts = import ../../pkgs/google-fonts.nix { inherit pkgs; }; # Exo 2, Rajdhani
in
{
  fonts = {
    enableDefaultPackages = false; # Default set: duplicates + CJK, unifont, freefont, gyre

    packages = with pkgs; [
      noto-fonts
      noto-fonts-color-emoji
      nerd-fonts.meslo-lg
      googleFonts
      # Metric-compatible MS font stand-ins: Arial/Times/Courier, Calibri
      liberation_ttf
      carlito
      dejavu_fonts # Fallback for Java, Xwayland apps
    ];

    fontconfig = {
      defaultFonts = {
        sansSerif = [ "Exo 2" ];
        serif = [ "Exo 2" ];
        monospace = [ "MesloLGM Nerd Font Mono" ];
        emoji = [ "Noto Color Emoji" ];
      };
      subpixel.rgba = "rgb";
      hinting.style = "slight";
    };
  };
}
