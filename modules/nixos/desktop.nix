# Hyprland session (UWSM), Noctalia Greeter login, portals, keyring
{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  hyprland = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  programs.hyprland = {
    enable = true;
    withUWSM = true;
    package = hyprland.hyprland;
    portalPackage = hyprland.xdg-desktop-portal-hyprland;
  };

  xdg.portal = {
    extraPortals = [
      pkgs.xdg-desktop-portal-gtk
      inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
    config.hyprland = {
      default = [
        "hyprland"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = [
        "luciole"
        "gtk"
      ];
    };
  };

  systemd.tmpfiles.packages = [ pkgs.noctalia-greeter ];

  systemd.services.noctalia-greeter-setup = {
    description = "Generate Noctalia Greeter appearance config";
    after = [ "systemd-tmpfiles-setup.service" ];
    before = [ "greetd.service" ];
    # Wanted, NOT required: switch restarts this unit, Requires= would stop greetd and kill the session
    wantedBy = [ "greetd.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      Environment = [ "GREETER_USER=greeter" ];
      ExecStart = "${lib.getExe' pkgs.noctalia-greeter "noctalia-greeter-apply-appearance"} --setup-system";
    };
  };

  services.greetd = {
    enable = true;
    settings.default_session = {
      user = "greeter";
      command = lib.getExe pkgs.noctalia-greeter;
    };
  };

  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;

  programs.dconf.enable = true;
  services.gvfs.enable = true;
  services.udisks2.enable = true;
}
