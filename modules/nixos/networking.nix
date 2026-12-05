# NetworkManager, wifi, Mullvad VPN (DNS in dns.nix)
{ pkgs, ... }:

{
  networking.networkmanager = {
    enable = true;
    wifi = {
      powersave = true;
      # New MAC per network and per scan
      macAddress = "random";
      scanRandMacAddress = true;
    };
  };

  services.mullvad-vpn = {
    enable = true;
    package = pkgs.mullvad-vpn; # With GUI
  };
}
