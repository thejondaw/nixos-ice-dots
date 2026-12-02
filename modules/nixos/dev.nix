{ user, ... }:

{
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  systemd.services."user@".serviceConfig.Delegate = "cpu cpuset io memory pids";
  boot.kernelModules = [
    "ip_tables"
    "iptable_nat"
    "ip6_tables"
    "ip6table_nat"
  ];

  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;
  # vms reach only libvirt's dhcp + dns on the host
  networking.firewall.interfaces.virbr0 = {
    allowedUDPPorts = [
      53
      67
    ];
    allowedTCPPorts = [ 53 ];
  };

  users.users.${user}.extraGroups = [ "libvirtd" ];
}
