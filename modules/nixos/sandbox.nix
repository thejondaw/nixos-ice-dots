# Firejail for apps handling untrusted content
{
  config,
  lib,
  pkgs,
  user,
  ...
}:

let
  home = config.users.users.${user}.home;
  profile = name: "${pkgs.firejail}/etc/firejail/${name}.profile";

  # Links leave sandbox via portal: browser started inside can't reach running one
  portalOpen = pkgs.writeShellScriptBin "xdg-open" ''
    case "$1" in
      file://* | /*) exec /run/current-system/sw/bin/xdg-open "$@" ;;
      *://*) exec ${pkgs.glib.bin}/bin/gdbus call --session --dest org.freedesktop.portal.Desktop \
        --object-path /org/freedesktop/portal/desktop \
        --method org.freedesktop.portal.OpenURI.OpenURI "" "$1" {} >/dev/null ;;
      *) exec /run/current-system/sw/bin/xdg-open "$@" ;;
    esac
  '';

  # Tray icon via StatusNotifier
  tray = [ "--dbus-user.talk=org.kde.StatusNotifierWatcher" ];

  telegram = {
    executable = "${lib.getBin pkgs.telegram-desktop}/bin/Telegram";
    profile = profile "telegram-desktop";
    extraArgs = [
      # Noctalia theme, importable in Telegram settings
      "--whitelist=${home}/.config/telegram-desktop/themes"
      "--read-only=${home}/.config/telegram-desktop/themes"
      "--dbus-user.talk=org.freedesktop.portal.Desktop"
      "--env=BROWSER=${portalOpen}/bin/xdg-open"
      "--env=PATH=${portalOpen}/bin:/run/current-system/sw/bin"
    ]
    ++ tray;
  };

  # Firejail join-or-start broken (0.9.80): join running sandbox by hand
  vesktopSandboxed = lib.hiPrio (
    pkgs.writeShellScriptBin "vesktop" ''
      exe=${lib.getBin pkgs.vesktop}/bin/vesktop
      if /run/wrappers/bin/firejail --list | grep -q '^[0-9]*:[^:]*:vesktop:'; then
        exec /run/wrappers/bin/firejail --quiet --join=vesktop "$exe" "$@"
      fi
      exec /run/wrappers/bin/firejail --profile=${profile "vesktop"} -- "$exe" "$@"
    ''
  );
in
{
  # Here, NOT home.packages: user profile earlier in PATH would skip wrappers
  environment.systemPackages = [
    pkgs.telegram-desktop
    pkgs.vesktop
    vesktopSandboxed
    pkgs.qbittorrent
  ];

  programs.firejail = {
    enable = true;
    wrappedBinaries = {
      # .desktop and autostart call "Telegram"
      Telegram = telegram;
      telegram-desktop = telegram;
      qbittorrent = {
        executable = "${lib.getBin pkgs.qbittorrent}/bin/qbittorrent";
        profile = profile "qbittorrent";
      };
    };
  };

  home-manager.users.${user} = {
    # Vesktop rules in .local: --join rejects extra args
    # Tray: Electron owns org.freedesktop.StatusNotifierItem-<pid>; firejail wildcards ONLY after a dot,
    # so whole org.freedesktop.* (names in use can't be taken over)
    xdg.configFile."firejail/vesktop.local".text = ''
      dbus-user.talk org.kde.StatusNotifierWatcher
      dbus-user.own org.freedesktop.*
    '';

    # qBittorrent profile keeps a sliver of /etc; qt6ct plugin and icons live in /etc/profiles
    # Tray: profile has no D-Bus; Qt owns org.kde.StatusNotifierItem-<pid>-<n> (wildcard ONLY after a dot)
    xdg.configFile."firejail/qbittorrent.local".text = ''
      private-etc profiles
      ignore dbus-user none
      dbus-user filter
      dbus-user.talk org.kde.StatusNotifierWatcher
      dbus-user.own org.kde.*
    '';
  };
}
