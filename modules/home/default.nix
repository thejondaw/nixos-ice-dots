{
  home.stateVersion = "26.05"; # Don't change
  programs.home-manager.enable = true;
  xdg.enable = true;

  imports = [
    ./hyprland.nix
    ./noctalia.nix
    ./theme.nix
    ./terminal.nix
    ./apps.nix
    ./vim.nix
    ./privacy.nix
    ./dev.nix
    ./git.nix
    ./zed.nix
  ];
}
