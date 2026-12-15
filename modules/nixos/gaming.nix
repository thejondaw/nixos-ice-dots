# Games: Steam + Proton, Wine, Lutris, GameMode, Gamescope, MangoHud
{
  config,
  pkgs,
  user,
  ...
}:

let
  data = config.home-manager.users.${user}.xdg.dataHome;
  home = config.users.users.${user}.home;

  # Lutris settings: repo file copied ONCE (only if missing), $HOME -> real home dir
  lutrisSystem = pkgs.writeText "system.yml" (
    builtins.replaceStrings [ "$HOME" ] [ home ] (builtins.readFile ../../home/config/lutris/system.yml)
  );
  seed = src: dst: ''
    if [ ! -e "${dst}" ]; then
      run mkdir -p "$(dirname "${dst}")"
      run install -m 600 ${src} "${dst}"
    fi
  '';
in
{
  # Also turns on 32-bit graphics drivers (hardware.graphics.enable32Bit)
  programs.steam = {
    enable = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ]; # GE-Proton: extra fixes, codecs
    protontricks.enable = true;
    # Remote Play, LAN transfers: ports stay CLOSED
  };

  # gamemoderun %command%: performance governor + higher priority while a game runs
  programs.gamemode.enable = true;
  users.users.${user}.extraGroups = [ "gamemode" ]; # Polkit lets the group switch governor

  # gamescope -W 1920 -H 1200 -f -- %command%: own compositor for picky games
  programs.gamescope.enable = true;

  environment.systemPackages = with pkgs; [
    wineWow64Packages.stagingFull # wine: .exe outside Steam and Lutris
    winetricks
    lutris
    protonup-qt # More Proton/Wine builds, per game
    mangohud # MANGOHUD=1 %command%: FPS, frame time, temps overlay
  ];

  # Function: lib.hm exists ONLY in Home Manager's lib
  home-manager.users.${user} =
    { lib, ... }:
    {
      home.activation.seedLutris = lib.hm.dag.entryAfter [ "writeBoundary" ] (
        seed ../../home/config/lutris/lutris.conf "${data}/lutris/lutris.conf"
        + seed lutrisSystem "${data}/lutris/system.yml"
      );
    };
}
