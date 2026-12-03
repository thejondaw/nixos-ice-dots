{ pkgs, ... }:

let
  # WiFi-band a|bg|auto: band for the connected WiFi
  wifiBand = pkgs.writeShellApplication {
    name = "wifi-band";
    runtimeInputs = with pkgs; [
      networkmanager
      gnugrep
      coreutils
    ];
    text = ''
      con=$(nmcli -t -f NAME,TYPE connection show --active | grep -m1 ':802-11-wireless$' | cut -d: -f1 || true)
      [ -n "$con" ] || { echo "no wifi connected"; exit 1; }
      case "''${1:-}" in
        a | bg) band=$1 ;;
        auto) band="" ;;
        *) echo "usage: wifi-band a|bg|auto"; exit 1 ;;
      esac
      nmcli connection modify "$con" 802-11-wireless.band "$band"
      nmcli connection up "$con" >/dev/null
      echo "$con: band ''${band:-auto}"
      nmcli -f IN-USE,BSSID,FREQ,SIGNAL device wifi list | grep '^\*' || true
    '';
  };
in

{
  # Fish: autosuggestions, highlighting and up-arrow history search are built in
  programs.fish = {
    enable = true;

    plugins =
      map
        (name: {
          inherit name;
          inherit (pkgs.fishPlugins.${name}) src;
        })
        [
          "fzf-fish" # CTRL+R History, CTRL+Alt+F files, CTRL+Alt+L Git log, CTRL+Alt+S Git status
          "done" # Notification when a command running 10s+ finishes
          "autopair" # Closing brackets and quotes
          "puffer" # !! last command, !$ last arg, ... -> ../..
          "sponge" # Failed commands (typos) drop out of history
        ];

    # Expand on Space/Enter, so the real command stays in history
    shellAbbrs = {
      tarnow = "tar -acf";
      untar = "tar -zxvf";
      wget = "wget -c";
      psmem = "ps auxf | sort -nr -k 4";
      psmem10 = "ps auxf | sort -nr -k 4 | head -10";
      jctl = "journalctl -p 3 -xb";
      tb = "nc termbin.com 9999";

      # NixOS ReBuild/UpDate/CleanUp via nh; app GUI settings go into the repo first
      rebuild = "sync-settings && nh os switch && hyprctl reload"; # reload: hyprland can read the config before the new files are linked
      update = "sync-settings && nh os switch --update";
      cleanup = "nh clean all";

      # Pin current WiFi to a band
      wifi5 = "wifi-band a";
      wifi24 = "wifi-band bg";
      wifiauto = "wifi-band auto";
      # Immutable flag: nobody, root included, can change or delete the file
      lock = "sudo chattr +i";
      unlock = "sudo chattr -i";
    };

    shellAliases = {
      ls = "eza -al --color=always --group-directories-first --icons=always";
      la = "eza -a --color=always --group-directories-first --icons=always";
      ll = "eza -l --color=always --group-directories-first --icons=always";
      lt = "eza -aT --color=always --group-directories-first --icons=always";
      "l." = "eza -a | grep -e '^\\.'";
      grep = "grep --color=auto";
      history = "builtin history --show-time='%F %T  '";
      # half speed (delay 8 of 10), rainbow mode cycles all theme terminal colors
      cmatrix = "cmatrix -u 8 -r -b";
      speedtest = "speedtest --secure";
    };

    functions.backup = "cp -- $argv[1] $argv[1].bak";
    # kitty tab title: running command (if any) and the current folder only, ~ for home
    functions.fish_title = ''
      set -q argv[1]; and echo -n (string sub -l 20 -- $argv[1])" "
      if test "$PWD" = "$HOME"
        echo "~"
      else
        path basename -- $PWD
      end
    '';

    interactiveShellInit = ''
      set -g fish_greeting
      dircolors -c | source
      set -gx MANROFFOPT -c
      set -gx MANPAGER "sh -c 'col -bx | bat -l man -p'"

      # done: quiet notification after 10s
      set -g __done_min_cmd_duration 10000
      set -g __done_notification_urgency_level low

      # colors by palette index: they follow the noctalia terminal scheme
      # (brblack is near-black in this palette: only as a background)
      set -g fish_color_command cyan --bold
      set -g fish_color_keyword magenta --bold
      set -g fish_color_param normal
      set -g fish_color_option blue
      set -g fish_color_quote yellow
      set -g fish_color_redirection magenta
      set -g fish_color_end magenta
      set -g fish_color_operator magenta
      set -g fish_color_escape cyan
      set -g fish_color_comment white --dim --italics
      set -g fish_color_autosuggestion white --dim
      set -g fish_color_error red --bold
      set -g fish_color_valid_path --underline
      set -g fish_color_search_match --background=brblack
      set -g fish_color_selection --background=brblack
      set -g fish_pager_color_prefix cyan --bold
      set -g fish_pager_color_completion normal
      set -g fish_pager_color_description yellow --dim
      set -g fish_pager_color_progress magenta
      set -g fish_pager_color_selected_background --background=brblack
    '';
  };

  home.sessionPath = [ "$HOME/.local/bin" ];

  home.packages = with pkgs; [
    eza
    libnotify
    wifiBand
    ripgrep
    fd
    jq
    file
    unzip
    p7zip
    cmatrix
    speedtest-cli
  ];

  programs.bat.enable = true;

  programs.kitty = {
    enable = true;
    font = {
      name = "Geist Mono Nerd Font Mono";
      size = 14;
    };
    shellIntegration.mode = "no-rc no-cursor"; # Home-Manager sources it
    settings = {
      background_opacity = "0.6";
      cursor_shape = "block";
      cursor_trail = 1; # Built-in trail: Draws only while it fades, no constant redraw
      window_padding_width = 25;
      confirm_os_window_close = 0;
      tab_bar_style = "custom"; # tab_bar.py
      active_tab_font_style = "bold";
      inactive_tab_font_style = "bold";
    };
    # New Tab/Window opens in the directory of the current one
    keybindings = {
      "ctrl+shift+t" = "new_tab_with_cwd";
      "ctrl+shift+enter" = "new_window_with_cwd";
    };
    extraConfig = "include themes/noctalia.conf";
  };
  xdg.configFile."kitty/tab_bar.py".source = ../../home/config/kitty/tab_bar.py;

  programs.btop = {
    enable = true;
    settings = {
      color_theme = "noctalia";
      theme_background = false;
      truecolor = true;
      rounded_corners = false;
      graph_symbol = "braille";
      shown_boxes = "proc mem net cpu";
      update_ms = 2000;
      proc_sorting = "memory";
    };
  };

  # Boxed table without a logo, colors from hypr colors.lua
  programs.fastfetch.enable = true;
  xdg.configFile."fastfetch/config.jsonc".source = ../../home/config/fastfetch/config.jsonc;
  xdg.configFile."fastfetch/arasaka.ansi".source = ../../home/config/fastfetch/arasaka.ansi;
}
