# ClamAV for manual scans (clamscan <path>); updater keeps signatures fresh, no daemon
{ pkgs, ... }:

{
  services.clamav.updater.enable = true;
  environment.systemPackages = [ pkgs.clamav ];
}
