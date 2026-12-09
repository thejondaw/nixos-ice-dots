# Base hardening: root, TPM, PAM, sudo, SSH, firewall, AppArmor, USBGuard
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

  # Fingerprint (reader in hardware.nix)
  security.pam.services = {
    # FIRST login by password: unlocks gnome-keyring, finger can't
    greetd.fprintAuth = false;
    sudo.fprintAuth = host.fingerprint;
    login.fprintAuth = host.fingerprint; # Noctalia lock screen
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

  # sudo-rs, wheel ONLY; same PAM "sudo" service (fingerprint)
  security.sudo.enable = false;
  security.sudo-rs = {
    enable = true;
    execWheelOnly = true;
  };

  # D-Bus calls through AppArmor profiles (firejail one allows D-Bus)
  services.dbus.apparmor = "enabled";

  security.apparmor = {
    enable = true;
    killUnconfinedConfinables = true;
    # AppArmor alone loads no profiles: this one confines EVERY firejail sandbox
    policies.firejail-default.path = "${pkgs.firejail}/etc/apparmor.d/firejail-default"; # Path, NOT readFile: no build during eval
    # Profile allows exec ONLY from /usr, /bin, /opt: add nix store
    includes."local/firejail-default" = "/{,run/firejail/mnt/oroot/}nix/store/** ix,";
    packages = with pkgs; [
      apparmor-utils
      apparmor-profiles
    ];
  };

  # Blocks EVERY USB device not listed
  services.usbguard = {
    enable = host.usbguard;
    dbus.enable = true;
    implicitPolicyTarget = "block";
    # Device list: hosts/<host>/usbguard.nix
  };

  # Explicit, kernel defaults can change: ptrace ONLY own children, no kernel log,
  # no unprivileged BPF, hardened BPF JIT, no kexec
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 1;
    "kernel.dmesg_restrict" = 1;
    "kernel.unprivileged_bpf_disabled" = 1;
    "net.core.bpf_jit_harden" = 2;
    "kernel.kexec_load_disabled" = 1;
  };

  security.unprivilegedUsernsClone = true; # firejail, rootless docker, browser sandboxes
}
