# ClamAV, manual scans (clamscan <path>); signatures auto-updated, no daemon
{ pkgs, ... }:

{
  services.clamav.updater.enable = true;
  environment.systemPackages = [ pkgs.clamav ];
}
