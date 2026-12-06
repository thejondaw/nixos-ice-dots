# Zen: firejail wrapper, sandbox tweaks, prefs from home/config/zen/user.js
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
  # Here, NOT home.packages: user profile earlier in PATH would skip wrapper
  environment.systemPackages = [ zen ];

  programs.firejail.wrappedBinaries = {
    zen-beta = {
      executable = "${lib.getBin zen}/bin/zen-beta";
      profile = "${pkgs.firejail}/etc/firejail/zen.profile";
      extraArgs = [
        # Else Zen uses empty ~/.zen, NOT ~/.config/zen; \\\ keeps literal ${HOME}
        "--ignore=mkdir \\\${HOME}/.zen"
        "--whitelist=${home}/.config/zen"
        # Noctalia userChrome.css imports
        "--whitelist=${home}/.cache/noctalia/zen-browser"
        "--read-only=${home}/.cache/noctalia/zen-browser"
        "--dbus-user.talk=org.freedesktop.portal.Desktop"
        # tg:// and other app links via portal, sandbox sees NO handlers
        "--env=GIO_USE_PORTALS=1"
      ];
    };
  };

  # Function module: lib.hm (activation) exists ONLY in HM
  home-manager.users.${user} =
    { lib, ... }:
    {
      # Widevine runs from profile dir, home noexec in sandbox (as BROWSER_ALLOW_DRM);
      # downloads and cache stay noexec
      xdg.configFile."firejail/zen.local".text = ''
        whitelist ''${PICTURES}
        ignore noexec ''${HOME}
        noexec ''${DOWNLOADS}
        noexec ''${HOME}/.cache
      '';

      # File picker, open-with, links via portals (sandbox has no handlers);
      # copied ONCE into every profile without one (new profile: next rebuild)
      home.activation.zenUserJs = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        for profile in "${home}"/.config/zen/*/prefs.js; do
          dir="$(dirname "$profile")"
          [ -e "$profile" ] && [ ! -e "$dir/user.js" ] || continue
          run install -m 644 ${../../home/config/zen/user.js} "$dir/user.js"
        done
      '';
    };
}
