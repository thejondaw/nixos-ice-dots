{
  inputs,
  host,
  pkgs,
  user,
  gitIdentity,
  ...
}:

{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  programs.fish.enable = true;

  users.users.${user} = {
    isNormalUser = true;
    description = user;
    shell = pkgs.fish;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "i2c"
    ];
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-bak";
    extraSpecialArgs = {
      inherit
        inputs
        host
        user
        gitIdentity
        ;
    };
    users.${user} = import ../home;
  };
}
