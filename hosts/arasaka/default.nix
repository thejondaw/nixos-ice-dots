# hardware of this machine: generated config, disk layout, vendor modules, usb allow list
{ inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    ./usbguard.nix

    inputs.nixos-hardware.nixosModules.common-cpu-intel-cpu-only # graphics: `gpu` in host.nix
    inputs.nixos-hardware.nixosModules.lenovo-thinkpad-t14
  ];

  tuning = {
    scx.enable = false;
    ananicy.enable = true;
  };

  system.stateVersion = "26.05";
}
