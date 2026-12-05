{
  host,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

  environment.systemPackages = lib.optional host.secureBoot pkgs.sbctl;

  boot = {
    kernelPackages = pkgs.linuxPackages_latest;

    loader = {
      # Lanzaboote replaces it; settings (limit, editor) still apply
      systemd-boot = {
        enable = lib.mkForce (!host.secureBoot);
        configurationLimit = 10;
        editor = false;
      };
      efi.canTouchEfiVariables = true;
      timeout = 2;
    };

    # Secure Boot: signs EVERY generation with sbctl keys
    lanzaboote = {
      enable = host.secureBoot;
      pkiBundle = "/var/lib/sbctl";
    };

    initrd.systemd.enable = true;
    initrd.verbose = false;
    consoleLogLevel = 3;

    # Boot splash: NixOS logo, chasing light, glitch burst; LUKS PIN prompt
    plymouth = {
      enable = true;
      theme = "nixos-chase-glitch";
      # Theme always says "Enter Password:": show systemd prompt (PIN with TPM, else password)
      themePackages = [
        (
          inputs.nix-packages.packages.${pkgs.stdenv.hostPlatform.system}.plymouth-nixos-chase-glitch.overrideAttrs
            (old: {
              installPhase = old.installPhase + ''
                substituteInPlace "$themedir/nixos-chase-glitch.script" \
                  --replace-fail "DisplayPasswordCallback(nil, bulletCount)" "DisplayPasswordCallback(prompt, bulletCount)" \
                  --replace-fail 'Image.Text("Enter Password:", 1, 1, 1)' 'Image.Text(prompt, 1, 1, 1)'
              '';
            })
        )
      ];
    };
    kernelParams = [
      "quiet" # splash, loglevel come from plymouth/consoleLogLevel
      "rd.udev.log_level=3"
      "udev.log_priority=3"
      "nowatchdog"
      "zswap.enabled=0"
    ];

    tmp.cleanOnBoot = true;
  };
}
