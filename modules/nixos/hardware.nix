# devices: bluetooth, firmware, video decoding, monitor i2c, fingerprint reader
{
  host,
  lib,
  pkgs,
  ...
}:

{
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = false;
  };

  services.fwupd.enable = true;

  # intel media driver for video decoding
  environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";

  # ddcutil: external monitor brightness
  hardware.i2c.enable = true;

  services.fprintd = lib.mkIf host.fingerprint {
    enable = true;
    package = pkgs.fprintd-tod;
    tod = {
      enable = true;
      driver = pkgs.libfprint-2-tod1-goodix;
    };
  };
}
