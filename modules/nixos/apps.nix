{ pkgs, ... }:

{
  programs.nix-ld.enable = true;

  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  environment.systemPackages = with pkgs; [
    git
    curl
    wget
    pciutils
    usbutils
    lm_sensors
  ];
}
