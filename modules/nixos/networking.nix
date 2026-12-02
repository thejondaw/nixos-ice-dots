# NetworkManager, wifi, Mullvad VPN (DNS in dns.nix)
{ pkgs, ... }:

{
  networking.networkmanager = {
    enable = true;
    wifi = {
      powersave = true;
      # new MAC per network and per scan
      macAddress = "random";
      scanRandMacAddress = true;
    };
  };

  services.mullvad-vpn = {
    enable = true;
    package = pkgs.mullvad-vpn; # with GUI
  };
}
