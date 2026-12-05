{ pkgs, ... }:

let
  googleFonts = import ../../pkgs/google-fonts.nix { inherit pkgs; }; # Exo 2, Rajdhani
in
{
  fonts = {
    packages = with pkgs; [
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      nerd-fonts.jetbrains-mono
      nerd-fonts.meslo-lg
      nerd-fonts.geist-mono
      googleFonts
      # Metric-compatible MS font stand-ins: Arial/Times/Courier, Calibri, Cambria, Georgia
      liberation_ttf
      carlito
      caladea
      gelasio
    ];

    fontconfig = {
      defaultFonts = {
        sansSerif = [ "Geist Mono Nerd Font" ];
        serif = [ "Geist Mono Nerd Font" ];
        monospace = [ "Geist Mono Nerd Font Mono" ];
        emoji = [ "Noto Color Emoji" ];
      };
      subpixel.rgba = "rgb";
      hinting.style = "slight";
    };
  };
}
