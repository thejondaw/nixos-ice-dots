# base hardening: root, tpm, pam, sudo, ssh, firewall, apparmor, usbguard
{
  host,
  pkgs,
  user,
  ...
}:

{
  users.users.root.hashedPassword = "!";

  # chattr/lsattr: immutable files (lock / unlock aliases)
  environment.systemPackages = [ pkgs.e2fsprogs ];

  security.tpm2 = {
    enable = true;
    pkcs11.enable = true;
    tctiEnvironment.enable = true;
  };

  # fingerprint (reader in hardware.nix)
  security.pam.services = {
    # first login by password: it unlocks gnome-keyring, a finger cant
    greetd.fprintAuth = false;
    sudo.fprintAuth = host.fingerprint;
    login.fprintAuth = host.fingerprint; # noctalia lock screen
  };

  services.openssh = {
    enable = false;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowUsers = [ user ];
    };
  };

  networking.firewall.enable = true;

  # sudo in rust, executable by wheel only; uses the same pam "sudo" service (fingerprint)
  security.sudo.enable = false;
  security.sudo-rs = {
    enable = true;
    execWheelOnly = true;
  };

  # d-bus calls go through apparmor profiles (firejail one allows d-bus)
  services.dbus.apparmor = "enabled";

  security.apparmor = {
    enable = true;
    killUnconfinedConfinables = true;
    # apparmor alone loads no profiles: this one confines every firejail sandbox
    policies.firejail-default.profile = builtins.readFile "${pkgs.firejail}/etc/apparmor.d/firejail-default";
    # profile only allows exec from /usr, /bin, /opt: add the nix store
    includes."local/firejail-default" = "/{,run/firejail/mnt/oroot/}nix/store/** ix,";
    packages = with pkgs; [
      apparmor-utils
      apparmor-profiles
    ];
  };

  # blocks every usb device not listed below
  services.usbguard = {
    enable = host.usbguard;
    dbus.enable = true;
    implicitPolicyTarget = "block";
    # device list: hosts/<host>/usbguard.nix
  };

  # explicit, kernel defaults can change: ptrace only on own children, no kernel log /
  # unprivileged bpf for users, hardened bpf jit, no kexec into another kernel
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 1;
    "kernel.dmesg_restrict" = 1;
    "kernel.unprivileged_bpf_disabled" = 1;
    "net.core.bpf_jit_harden" = 2;
    "kernel.kexec_load_disabled" = 1;
  };

  security.unprivilegedUsernsClone = true; # firejail, rootless docker, browser sandboxes
}
