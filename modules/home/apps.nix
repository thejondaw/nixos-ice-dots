{
  config,
  lib,
  pkgs,
  ...
}:

let
  # App configs: repo file copied ONCE (only if missing)
  seed = src: dst: ''
    if [ ! -e "${dst}" ]; then
      run mkdir -p "$(dirname "${dst}")"
      run install -m 600 ${src} "${dst}"
    fi
  '';
  cfg = config.xdg.configHome;
  data = config.xdg.dataHome;

  # $HOME in repo file -> real home dir
  lutrisSystem = pkgs.writeText "system.yml" (
    builtins.replaceStrings [ "$HOME" ] [ config.home.homeDirectory ] (
      builtins.readFile ../../home/config/lutris/system.yml
    )
  );
in
{
  home.activation.seedAppSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    seed ../../home/config/kdeglobals "${cfg}/kdeglobals"
    + seed ../../home/config/luciole/settings.toml "${cfg}/luciole/settings.toml"
    + seed ../../home/config/vesktop/settings/settings.json "${cfg}/vesktop/settings/settings.json"
    + seed ../../home/config/keepassxc/keepassxc.ini "${cfg}/keepassxc/keepassxc.ini"
    + seed ../../home/config/haruna/haruna.conf "${cfg}/haruna/haruna.conf"
    + seed ../../home/config/qBittorrent/qBittorrent.conf "${cfg}/qBittorrent/qBittorrent.conf"
    + seed ../../home/config/Cryptomator/settings.json "${cfg}/Cryptomator/settings.json"
    + seed ../../home/config/onlyoffice/DesktopEditors.conf "${cfg}/onlyoffice/DesktopEditors.conf"
    + seed ../../home/config/lutris/lutris.conf "${data}/lutris/lutris.conf"
    + seed lutrisSystem "${data}/lutris/system.yml"
  );

  home.packages = with pkgs; [
    gnome-text-editor
    gnome-calculator
    loupe
    haruna
    pavucontrol
    nwg-look
    glib # gio: Electron apps (Obsidian) move files to trash with it

    # Personal
    keepassxc
    cryptomator
    obsidian
    mediawriter
    onlyoffice-desktopeditors
    chromium # Opens local files: Zen is firejailed

    # Gaming
    lutris
    protonup-qt
  ];

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    music = null;
    projects = null;
    publicShare = null;
    templates = null;
    videos = null;
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications =
      let
        apps = app: types: lib.genAttrs types (_: app);
      in
      apps "zen-beta.desktop" [
        "x-scheme-handler/http"
        "x-scheme-handler/https"
        "x-scheme-handler/mailto"
        "text/html"
      ]
      // apps "dev.noctalia.luciole.desktop" [
        "inode/directory"
        "application/zip"
        "application/x-7z-compressed"
        "application/x-rar"
        "application/vnd.rar"
        "application/x-tar"
        "application/x-compressed-tar"
        "application/x-bzip2-compressed-tar"
        "application/x-xz-compressed-tar"
        "application/x-zstd-compressed-tar"
        "application/gzip"
      ]
      // apps "org.gnome.TextEditor.desktop" [
        "text/plain"
        "text/markdown"
        "application/json"
        "application/x-yaml"
        "application/toml"
        "application/x-shellscript"
        "text/x-nix"
      ]
      // apps "org.gnome.Loupe.desktop" [
        "image/png"
        "image/jpeg"
        "image/webp"
        "image/gif"
        "image/svg+xml"
        "image/avif"
        "image/bmp"
        "image/tiff"
        "image/heic"
      ]
      // apps "onlyoffice-desktopeditors.desktop" [
        "application/pdf"
        # Microsoft Office: documents, templates, macro files, slideshows
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        "application/vnd.openxmlformats-officedocument.wordprocessingml.template"
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        "application/vnd.openxmlformats-officedocument.spreadsheetml.template"
        "application/vnd.openxmlformats-officedocument.presentationml.presentation"
        "application/vnd.openxmlformats-officedocument.presentationml.slideshow"
        "application/vnd.openxmlformats-officedocument.presentationml.template"
        "application/msword"
        "application/msword-template"
        "application/vnd.ms-word.document.macroEnabled.12"
        "application/vnd.ms-excel"
        "application/vnd.ms-excel.sheet.macroEnabled.12"
        "application/vnd.ms-excel.sheet.binary.macroEnabled.12"
        "application/vnd.ms-powerpoint"
        "application/vnd.ms-powerpoint.presentation.macroEnabled.12"
        "application/vnd.ms-powerpoint.slideshow.macroEnabled.12"
        # LibreOffice / OpenDocument
        "application/vnd.oasis.opendocument.text"
        "application/vnd.oasis.opendocument.text-template"
        "application/vnd.oasis.opendocument.spreadsheet"
        "application/vnd.oasis.opendocument.spreadsheet-template"
        "application/vnd.oasis.opendocument.presentation"
        "application/vnd.oasis.opendocument.presentation-template"
        "application/vnd.oasis.opendocument.graphics"
        # Apple iWork
        "application/vnd.apple.pages"
        "application/vnd.apple.numbers"
        "application/vnd.apple.keynote"
        "application/rtf"
        "text/csv"
        "text/tab-separated-values"
      ]
      // apps "org.kde.haruna.desktop" [
        "video/mp4"
        "video/x-matroska"
        "video/webm"
        "video/quicktime"
        "video/x-msvideo"
        "audio/mpeg"
        "audio/flac"
        "audio/ogg"
        "audio/x-wav"
      ];
  };
}
