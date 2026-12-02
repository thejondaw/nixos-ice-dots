{
  config,
  lib,
  pkgs,
  ...
}:

let
  hyprlandCursor = import ../../pkgs/hyprland-cursor.nix { inherit pkgs; };
in
{
  home.pointerCursor = {
    name = "hyprland_theme";
    package = hyprlandCursor;
    size = 24;
    gtk.enable = true;
    x11.enable = true;
  };

  gtk = {
    enable = true;
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    iconTheme = {
      name = "WhiteSur-dark";
      package = pkgs.whitesur-icon-theme;
    };
    font = {
      name = "Exo 2";
      size = 14;
    };
    gtk3.extraConfig = {
      gtk-application-prefer-dark-theme = 1;
      gtk-enable-event-sounds = 1;
      gtk-enable-input-feedback-sounds = 0;
    };
    gtk3.extraCss = ''@import url("noctalia.css");'';
    gtk4.extraCss = ''@import url("noctalia.css");'';
  };

  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
    gtk-theme = "adw-gtk3-dark";
    icon-theme = "WhiteSur-dark";
    cursor-theme = "hyprland_theme";
    font-name = "Exo 2 14";
  };

  # Session ENV (merged into the file from hyprland.nix)
  xdg.configFile."uwsm/env".text = ''
    export QT_QPA_PLATFORMTHEME="qt6ct"
    export HYPRCURSOR_THEME="hyprcursor_logo"
    export HYPRCURSOR_SIZE=24
    export XCURSOR_THEME="hyprland_theme"
    export XCURSOR_SIZE=24
  '';

  home.packages = [
    pkgs.qt6Packages.qt6ct
    pkgs.kdePackages.qtwayland
    pkgs.kdePackages.qtsvg
  ];

  xdg.configFile."qt6ct/qt6ct.conf".text = lib.generators.toINI { } {
    Appearance = {
      color_scheme_path = "${config.xdg.configHome}/qt6ct/colors/noctalia.conf";
      custom_palette = true;
      icon_theme = "WhiteSur-dark";
      # Open/Save via the FileChooser portal (Luciole), see nixos/desktop.nix
      standard_dialogs = "xdgdesktopportal";
      style = "Fusion";
    };
  };
}
