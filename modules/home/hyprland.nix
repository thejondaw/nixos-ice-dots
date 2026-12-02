{
  host,
  inputs,
  pkgs,
  ...
}:

let
  brightnessctl = "${pkgs.brightnessctl}/bin/brightnessctl";
  sleepCmd = if host.hibernate then "systemctl suspend-then-hibernate" else "systemctl suspend";

  # Run a command only on battery
  onBattery = cmd: "[ \"$(cat /sys/class/power_supply/AC/online)\" = 1 ] || ${cmd}";
  dimFlag = "$XDG_RUNTIME_DIR/hypridle-dimmed";
  hyprcyber = inputs.hyprcyber.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  xdg.configFile = {
    "hypr" = {
      source = ../../home/config/hypr;
      recursive = true;
    };
    # layouts from hosts/<host>/host.nix
    "hypr/config/keyboard.lua".text = ''
      hl.config({ input = { kb_layout = "${builtins.concatStringsSep "," host.keyboard}" } })
    '';
    "hypr/config/hyprcyber.lua".text = ''
      hl.plugin.load("${hyprcyber}/lib/libhyprcyber.so")
      hl.config({
        plugin = {
          hyprcyber = {
            size = 24,
            corners = "auto", -- only corners on the outer edge of the layout; alone or floating: both
            left_corner = "top_left",
            right_corner = "bottom_right",
            exclude = "zen-beta",
            no_maximized = false,
          },
        },
      })
    '';

    # Session environment
    "uwsm/env".text = ''
      export BROWSER=zen-beta
      export QT_QPA_PLATFORM="wayland;xcb"
      export ELECTRON_OZONE_PLATFORM_HINT=auto
      export NIXOS_OZONE_WL=1
      # Unsandboxed GTK3/GTK4 apps use the FileChooser portal (Luciole) too
      export GTK_USE_PORTAL=1
      export GDK_DEBUG=portals
      # no input method here: qt skips text-input-v3 (log spam), compose/dead keys still work
      export QT_IM_MODULE=compose
    '';
  };

  home.packages = with pkgs; [
    grim
    slurp
    satty
    hyprpicker
    wl-clipboard
    pkgs.brightnessctl # plain name is the path string from let
    ddcutil
    playerctl
  ];

  # Idle on battery: dim after 2.5 min, lock after 5, sleep after 15. Nothing on AC.
  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "noctalia msg session lock";
        before_sleep_cmd = "loginctl lock-session";
        ignore_dbus_inhibit = false;
      };
      listener = [
        {
          timeout = 150;
          on-timeout = onBattery "{ ${brightnessctl} -s set 10% && touch ${dimFlag}; }";
          on-resume = "[ -e ${dimFlag} ] && rm ${dimFlag} && ${brightnessctl} -r";
        }
        {
          timeout = 300;
          on-timeout = onBattery "loginctl lock-session";
        }
        {
          timeout = 900;
          on-timeout = onBattery sleepCmd;
        }
      ];
    };
  };
}
