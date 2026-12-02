# auditd: log what matters for spotting a compromise; `sudo audit-report` for a summary
{
  config,
  host,
  lib,
  pkgs,
  user,
  ...
}:

let
  home = config.users.users.${user}.home;
  watched = "${home}/Documents/nixos";

  persistDirs = [
    ".config/fish/config.fish"
    ".config/fish/conf.d"
    ".config/fish/functions"
    ".config/hypr"
    ".config/uwsm"
    ".config/environment.d"
    ".config/autostart"
    ".config/systemd/user"
    ".local/share/applications"
    ".local/bin"
  ];

  auditReport = pkgs.writeShellApplication {
    name = "audit-report";
    runtimeInputs = [
      config.security.audit.package
      pkgs.gnugrep
    ];
    text = ''
      [ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
      since="''${1:-today}" # today, yesterday, this-week, recent (10 min)
      echo "== events by rule ($since)"
      aureport -k --summary -ts "$since" -i || true
      echo "== failed logins / sudo"
      aureport -au --failed --summary -ts "$since" -i || true
      echo "== apparmor denials"
      ausearch -m AVC,USER_AVC -ts "$since" -i 2>/dev/null | grep -c 'apparmor="DENIED"' || true
      echo
      echo "details: sudo ausearch -k <rule> -ts $since -i"
    '';
  };

  # desktop notification for rare events; quiet during a rebuild and 60 s after
  auditAlert = pkgs.writeShellApplication {
    name = "audit-alert";
    runtimeInputs = with pkgs; [
      coreutils
      gnugrep
      gnused
      procps
      util-linux
      libnotify
    ];
    text = ''
      declare -A last
      quiet_until=0
      tail -n0 -F /var/log/audit/audit.log \
        | grep --line-buffered -E 'key="(modules|ptrace|identity|ssh|persistence)"' \
        | while read -r line; do
          now=$(date +%s)
          # root-owned only: a user process could fake the name in its args
          if pgrep -u 0 -f switch-to-configuration >/dev/null; then
            quiet_until=$((now + 60))
          fi
          [ "$now" -lt "$quiet_until" ] && continue
          key=$(sed -E 's/.*key="([^"]*)".*/\1/' <<<"$line")
          # one notification per rule per 5 min
          [ $((now - ''${last[$key]:-0})) -lt 300 ] && continue
          last[$key]=$now
          comm=$(sed -nE 's/.* comm="([^"]*)".*/\1/p' <<<"$line")
          runuser -u ${user} -- env DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u ${user})/bus" \
            notify-send -u critical -a audit "audit: $key" "''${comm:-?} | sudo ausearch -k $key -ts recent -i" || true
        done
    '';
  };
in
lib.mkIf host.audit {
  systemd.services.audit-alert = {
    description = "Desktop notifications for audit events";
    after = [ "auditd.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      ExecStart = lib.getExe auditAlert;
      Restart = "always";
      RestartSec = 5;
    };
  };

  # locked rules cant be reloaded: skip on rebuild instead of failing it (new rules load on reboot)
  systemd.services.audit-rules-nixos.serviceConfig.ExecCondition =
    pkgs.writeShellScript "audit-not-locked" ''
      ! ${lib.getExe' config.security.audit.package "auditctl"} -s | ${pkgs.gnugrep}/bin/grep -q '^enabled 2'
    '';

  security.audit = {
    # lock: rules cant be changed or audit turned off until reboot, root included
    enable = "lock";
    backlogLimit = 8192;
    # auditctl -R stops at the first bad rule: system rules first, home paths last
    rules = [
      # commands run as root by a logged-in user (sudo, pkexec, setuid; firejail too)
      "-a always,exit -F arch=b64 -S execve -F euid=0 -F auid>=1000 -F auid!=unset -k root-cmd"
      "-a always,exit -F arch=b32 -S execve -F euid=0 -F auid>=1000 -F auid!=unset -k root-cmd"
      # kernel modules loaded/removed
      "-a always,exit -F arch=b64 -S init_module,finit_module,delete_module -k modules"
      # one process reading/attaching to another (code injection, credential theft)
      "-a always,exit -F arch=b64 -S ptrace -F a0=0x10 -k ptrace"
      "-a always,exit -F arch=b64 -S ptrace -F a0=0x4206 -k ptrace"
      "-a always,exit -F arch=b64 -S process_vm_readv,process_vm_writev -k ptrace"
      # accounts and sudo rules
      "-w /etc/passwd -p wa -k identity"
      "-w /etc/shadow -p wa -k identity"
      "-w /etc/group -p wa -k identity"
      "-w /etc/sudoers -p wa -k identity"
      "-w /var/lib/sbctl -p rwa -k secureboot" # rebuild reads them too
      "-w /boot -p wa -k boot"
    ]
    # home: places malware uses to stay; home-manager owns them, so changes outside rebuild are suspicious
    ++ map (p: "-w ${home}/${p} -p wa -k persistence") persistDirs
    ++ [
      "-w ${home}/.ssh -p wa -k ssh"
      # last: may be missing on a fresh install
      # private folder: every access logged
      "-w ${watched} -p rwa -k private"
    ];
  };

  # watched dirs must exist or rule loading stops there (others come from home-manager)
  home-manager.users.${user}.home.file = builtins.listToAttrs (
    map (p: lib.nameValuePair "${p}/.keep" { text = ""; }) [
      ".config/autostart"
      ".config/environment.d"
      ".local/share/applications"
      ".local/bin"
    ]
  );

  security.auditd = {
    enable = true;
    settings = {
      max_log_file = 50; # MB, x10 files
      num_logs = 10;
      max_log_file_action = "rotate";
    };
  };

  environment.systemPackages = [
    auditReport
    pkgs.lynis # sudo lynis audit system: hardening report
  ];
}
