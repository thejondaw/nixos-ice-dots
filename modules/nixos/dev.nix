{ user, ... }:

{
  # Docker as own user: no root daemon, no docker group, ports behind firewall
  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true; # DOCKER_HOST -> your daemon
  };
  boot.kernel.sysctl."net.core.wmem_default" = 4194304; # Rootless network: bigger send buffer

  systemd.services."user@".serviceConfig.Delegate = "cpu cpuset io memory pids";
  boot.kernelModules = [
    "ip_tables"
    "iptable_nat"
    "ip6_tables"
    "ip6table_nat"
  ];

  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;
  # VMs reach ONLY libvirt DHCP + DNS on host
  networking.firewall.interfaces.virbr0 = {
    allowedUDPPorts = [
      53
      67
    ];
    allowedTCPPorts = [ 53 ];
  };

  users.users.${user}.extraGroups = [ "libvirtd" ];
}
