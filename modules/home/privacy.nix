{ pkgs, ... }:

{
  gtk.gtk3.extraConfig = {
    gtk-recent-files-enabled = false;
    gtk-recent-files-max-age = 0;
  };
  gtk.gtk4.extraConfig.gtk-recent-files-enabled = false;

  dconf.settings = {
    "org/gnome/desktop/privacy" = {
      remember-recent-files = false;
      recent-files-max-age = 0;
    };
    "org/gtk/settings/file-chooser".startup-mode = "cwd";
    "org/gtk/gtk4/settings/file-chooser".startup-mode = "cwd";
    "org/gnome/calculator".refresh-interval = 0;
  };

  # thumbnails show what images and videos were opened, even after the files are gone: wiped nightly
  systemd.user.services.clear-thumbnails = {
    Unit.Description = "Clear the thumbnail cache";
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.coreutils}/bin/rm -rf %h/.cache/thumbnails";
    };
  };
  systemd.user.timers.clear-thumbnails = {
    Timer = {
      OnCalendar = "00:00";
      Persistent = true; # laptop asleep at midnight: runs on wake
    };
    Install.WantedBy = [ "timers.target" ];
  };

  # nometa <files>: strip EXIF and other metadata before sending photos or screenshots
  home.packages = [ pkgs.exiftool ];
  programs.fish.shellAbbrs.nometa = "exiftool -all= -overwrite_original";
}
