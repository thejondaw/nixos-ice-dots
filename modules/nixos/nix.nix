{
  config,
  host,
  inputs,
  user,
  ...
}:

{
  nix = {
    channel.enable = false;
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      # only root: trusted users can make the daemon run commands as root
      trusted-users = [ "root" ];
      substituters = [
        "https://hyprland.cachix.org"
        "https://noctalia.cachix.org"
      ];
      trusted-public-keys = [
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      ];
    };
    optimise.automatic = true;
  };

  nixpkgs.config.allowUnfree = true;

  nixpkgs.overlays = [
    (_: prev: {
      # claude-code, zed from unstable, they move faster than stable
      inherit
        (import inputs.nixpkgs-unstable {
          inherit (prev.stdenv.hostPlatform) system;
          config.allowUnfree = true;
        })
        claude-code
        zed-editor
        ;
    })
  ];

  programs.nh = {
    enable = true;
    flake = "${config.users.users.${user}.home}/${host.repo}";
    clean = {
      enable = true;
      extraArgs = "--keep-since 7d --keep 5";
    };
  };
}
