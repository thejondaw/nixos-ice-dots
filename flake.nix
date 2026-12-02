{
  description = "NixOS on a ThinkPad T14 with Hyprland and Noctalia";

  nixConfig = {
    extra-substituters = [
      "https://hyprland.cachix.org"
      "https://noctalia.cachix.org"
    ];
    extra-trusted-public-keys = [
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # hyprland, noctalia: own nixpkgs, else their cachix builds miss
    hyprland.url = "github:hyprwm/Hyprland/v0.57.0";
    noctalia.url = "github:noctalia-dev/noctalia/cachix";
    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    # plymouth boot splash
    nix-packages = {
      url = "github:DanielTallon/nix-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # chamfered window corners
    hyprcyber = {
      url = "github:thejondaw/hyprcyber";
      inputs.hyprland.follows = "hyprland";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # disk layout as code: partitions a fresh disk on install, mounts it on every boot
    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      system = "x86_64-linux";
      inherit (nixpkgs) lib;
      pkgs = nixpkgs.legacyPackages.${system};

      # every folder in hosts/ is a machine, named after the folder: --flake .#<folder>
      hosts = lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./hosts));

      # overrides: host.nix values replaced, for the check with every feature off
      mkHost =
        name: overrides:
        let
          host = import ./hosts/${name}/host.nix // overrides;
        in
        lib.nixosSystem {
          specialArgs = {
            inherit inputs host;
            inherit (host) user;
            gitIdentity = host.git;
          };
          modules = [
            {
              nixpkgs.hostPlatform = system;
              networking.hostName = name;
            }
            ./hosts/${name}
            ./modules/nixos
          ];
        };

      # lint check over the repo: `nix flake check`
      lint =
        name: cmd:
        pkgs.runCommand "lint-${name}" { } ''
          cd ${./.}
          ${cmd}
          touch $out
        '';
      generated = lib.concatMapStringsSep " " (h: "hosts/${h}/hardware-configuration.nix") hosts;
    in
    {
      nixosConfigurations = lib.genAttrs hosts (name: mkHost name { });

      formatter.${system} = pkgs.nixfmt-tree;

      # tools to install the system and work on this repo: `nix develop`
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          git
          gh
          nh
          disko
          sbctl
          nixfmt
          deadnix
          statix
          gitleaks
        ];
        NIX_CONFIG = "extra-experimental-features = nix-command flakes";
      };

      checks.${system} = {
        format = lint "format" "${pkgs.nixfmt}/bin/nixfmt --check $(find . -name '*.nix')";
        deadnix = lint "deadnix" "${pkgs.deadnix}/bin/deadnix --fail --exclude ${generated} -- .";
        statix = lint "statix" "${pkgs.statix}/bin/statix check .";

        # same machine with every optional feature off must build too
        minimal =
          (mkHost (lib.head hosts) {
            secureBoot = false;
            usbguard = false;
            fingerprint = false;
            hibernate = false;
            battery = null;
            audit = false;
            gpu = {
              intel = false;
              amd = false;
              nvidia = false;
              prime = null;
            };
          }).config.system.build.toplevel;
      }
      # every host must build
      // lib.genAttrs hosts (name: self.nixosConfigurations.${name}.config.system.build.toplevel);
    };
}
