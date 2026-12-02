# DNS: mullvad tunnel DNS while connected, else encrypted DoT to mullvad (same blocklists)
# network DNS from DHCP is never used, except `sudo dns-portal on` for wifi login pages
{
  config,
  lib,
  pkgs,
  ...
}:

let
  dropin = "/run/systemd/resolved.conf.d/no-vpn.conf";
  portalFlag = "/run/dns-portal";
  wifiDns = "${pkgs.networkmanager}/bin/nmcli -g IP4.DNS,IP6.DNS device show";

  # ads, trackers, malware, social media; like the mullvad app settings
  noVpnConf = pkgs.writeText "no-vpn.conf" ''
    [Resolve]
    DNS=194.242.2.5#extended.dns.mullvad.net 2a07:e340::5#extended.dns.mullvad.net
    DNSOverTLS=yes
    Domains=~.
  '';

  dnsMode = pkgs.writeShellApplication {
    name = "dns-mode";
    runtimeInputs = with pkgs; [
      coreutils
      iproute2
      systemd
    ];
    text = ''
      want() {
        if ip link show wg0-mullvad >/dev/null 2>&1 || [ -e ${portalFlag} ]; then echo vpn; else echo dot; fi
      }
      # tunnel can flap during reconnect: reapply until state holds for a second
      applied=""
      for _ in 1 2 3 4 5; do
        w=$(want)
        [ "$w" = "$applied" ] && exit 0
        if [ "$w" = vpn ]; then
          rm -f ${dropin}
        else
          mkdir -p "$(dirname ${dropin})"
          cp ${noVpnConf} ${dropin}
        fi
        systemctl reload systemd-resolved
        applied=$w
        sleep 1
      done
    '';
  };

  # captive portal: hand the network's own DNS to resolved for a while
  dnsPortal = pkgs.writeShellApplication {
    name = "dns-portal";
    runtimeInputs = with pkgs; [
      coreutils
      gnugrep
      gnused
      networkmanager
      systemd
      dnsMode
      config.services.mullvad-vpn.package
    ];
    text = ''
      [ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
      dev=$(nmcli -t -f DEVICE,TYPE,STATE device | grep -m1 ':wifi:connected' | cut -d: -f1 || true)
      case "''${1:-}" in
        on)
          [ -n "$dev" ] || { echo "no wifi connected"; exit 1; }
          if mullvad lockdown-mode get | grep -q ': on'; then
            echo "mullvad lockdown blocks all traffic: mullvad lockdown-mode set off && mullvad disconnect"
            exit 1
          fi
          mapfile -t servers < <(${wifiDns} "$dev" | sed -e 's/ | /\n/g' -e 's/\\//g' | grep -v '^$')
          [ ''${#servers[@]} -gt 0 ] || { echo "network gave no DNS servers"; exit 1; }
          touch ${portalFlag}
          dns-mode
          resolvectl dns "$dev" "''${servers[@]}"
          resolvectl domain "$dev" '~.'
          echo "network DNS on $dev: ''${servers[*]}. after login: sudo dns-portal off"
          ;;
        off)
          rm -f ${portalFlag}
          [ -n "$dev" ] && resolvectl revert "$dev"
          dns-mode
          echo "back to encrypted DNS"
          ;;
        *) echo "usage: sudo dns-portal on|off"; exit 1 ;;
      esac
    '';
  };
in
{
  # NetworkManager keeps DHCP DNS to itself (no plaintext queries to the ISP);
  # mullvad talks to resolved directly, so the tunnel DNS still works
  networking.networkmanager = {
    dns = lib.mkForce "none";
    settings.main.systemd-resolved = false; # dns=none alone still pushes link DNS
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      FallbackDNS = "";
      # no LLMNR/mDNS answers on public wifi (port 5355 was open on all interfaces)
      LLMNR = false;
      MulticastDNS = false;
    };
  };

  environment.systemPackages = [
    dnsMode
    dnsPortal
  ];

  # rerun when the mullvad tunnel appears or goes away
  services.udev.extraRules = ''
    SUBSYSTEM=="net", KERNEL=="wg0-mullvad", ACTION=="add|remove", RUN+="${pkgs.systemd}/bin/systemctl restart --no-block dns-mode.service"
  '';

  systemd.services.dns-mode = {
    description = "Pick DNS by mullvad tunnel state";
    after = [ "systemd-resolved.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${dnsMode}/bin/dns-mode";
    };
  };
}
