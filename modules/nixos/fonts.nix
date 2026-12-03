{ pkgs, ... }:

let
  googleFonts = import ../../pkgs/google-fonts.nix { inherit pkgs; }; # exo 2, rajdhani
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
      # metric-compatible stand-ins for microsoft fonts: arial/times/courier, calibri, cambria, georgia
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
