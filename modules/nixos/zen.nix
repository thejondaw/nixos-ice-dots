# zen browser: firejail wrapper, its sandbox tweaks, and the prefs from home/config/zen/user.js
{
  config,
  inputs,
  lib,
  pkgs,
  user,
  ...
}:

let
  zen = inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default;
  home = config.users.users.${user}.home;
in
{
  # installed here, not in home.packages: user profile is earlier in PATH and would skip the wrapper
  environment.systemPackages = [ zen ];

  programs.firejail.wrappedBinaries = {
    zen-beta = {
      executable = "${lib.getBin zen}/bin/zen-beta";
      profile = "${pkgs.firejail}/etc/firejail/zen.profile";
      extraArgs = [
        # else zen picks up an empty ~/.zen instead of ~/.config/zen; \\\ keeps literal ${HOME}
        "--ignore=mkdir \\\${HOME}/.zen"
        "--whitelist=${home}/.config/zen"
        # noctalia userChrome.css imports
        "--whitelist=${home}/.cache/noctalia/zen-browser"
        "--read-only=${home}/.cache/noctalia/zen-browser"
        "--dbus-user.talk=org.freedesktop.portal.Desktop"
      ];
    };
  };

  # function module: lib.hm (activation) exists only in home-manager
  home-manager.users.${user} =
    { lib, ... }:
    {
      # widevine (spotify, netflix) runs from the profile dir, home is noexec in the sandbox
      # (firejail's own BROWSER_ALLOW_DRM does the same); downloads and cache stay noexec
      xdg.configFile."firejail/zen.local".text = ''
        whitelist ''${PICTURES}
        ignore noexec ''${HOME}
        noexec ''${DOWNLOADS}
        noexec ''${HOME}/.cache
      '';

      # file picker, open-with and links go through portals (sandbox has no handlers itself);
      # copied once into every profile that has none (a new profile gets it on the next rebuild)
      home.activation.zenUserJs = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        for profile in "${home}"/.config/zen/*/prefs.js; do
          dir="$(dirname "$profile")"
          [ -e "$profile" ] && [ ! -e "$dir/user.js" ] || continue
          run install -m 644 ${../../home/config/zen/user.js} "$dir/user.js"
        done
      '';
    };
}
