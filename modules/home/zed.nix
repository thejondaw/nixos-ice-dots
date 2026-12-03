# Zed: keys below are reapplied on every rebuild, anything else set in Zed stays local
{ pkgs, ... }:

{
  programs.zed-editor = {
    enable = true;
    # Nix language server + Formatter for the Nix extension
    extraPackages = with pkgs; [
      nixd
      nixfmt
    ];

    userSettings = {
      theme = {
        mode = "system";
        light = "Cyberpunk Scarlet Protocol Light";
        dark = "Cyberpunk Scarlet Protocol";
      };
      icon_theme = {
        mode = "system";
        light = "Catppuccin Mocha";
        dark = "Catppuccin Mocha";
      };
      ui_font_family = "Geist Mono Nerd Font Mono";
      ui_font_weight = 600;
      ui_font_size = 18;
      buffer_font_family = "Geist Mono Nerd Font Mono";
      buffer_font_fallbacks = [ "Geist Mono Nerd Font Mono" ];
      buffer_font_features.calt = true; # Ligatures
      buffer_font_size = 16;
      buffer_line_height = "comfortable";
      agent_ui_font_size = 20;
      markdown_preview.font_size = 18;

      # Motion and highlights
      cursor_animation.enabled = true; # cursor glides to the new position
      cursor_shape = "bar";
      cursor_blink = true;
      current_line_highlight = "all";
      colorize_brackets = true;
      indent_guides = {
        enabled = true;
        coloring = "indent_aware";
        active_line_width = 2;
      };
      active_pane_modifiers.inactive_opacity = 0.85; # Dim unfocused splits
      # VSCode-like MiniMap: every editor, visible viewport box, current line marked
      minimap = {
        show = "always";
        display_in = "all_editors";
        thumb = "always";
        thumb_border = "full";
        current_line_highlight = "line";
        max_width_columns = 100;
      };
      scrollbar.show = "never"; # The MiniMap does the job
      sticky_scroll.enabled = false;
      tabs = {
        file_icons = true;
        git_status = true;
      };
      tab_bar.show_tab_bar_buttons = false;
      status_bar."experimental.show" = true; # Bottom bar: panel buttons (files, git, outline)
      vertical_scroll_margin = 5;
      minimum_split_diff_width = 100;

      # Clean title bar: no account, sign in, banners
      title_bar = {
        show_sign_in = false;
        show_user_picture = false;
        show_user_menu = false;
        show_onboarding_banner = false;
      };

      # Editing
      base_keymap = "VSCode";
      autosave = "on_focus_change";
      soft_wrap = "editor_width";
      format_on_save = "on";
      ensure_final_newline_on_save = true;
      remove_trailing_whitespace_on_save = true;
      inlay_hints.enabled = true;
      git.inline_blame.delay_ms = 600; # Blame only after a pause on a line
      show_edit_predictions = false;

      terminal = {
        font_family = "Geist Mono Nerd Font Mono";
        cursor_shape = "bar";
        blinking = "on";
      };

      languages.Nix = {
        language_servers = [
          "nixd"
          "!nil"
        ];
        formatter.external.command = "nixfmt";
      };

      # Nix updates Zed; No Telemetry
      auto_update = false;
      telemetry = {
        diagnostics = false;
        metrics = false;
      };
    };
  };
}
