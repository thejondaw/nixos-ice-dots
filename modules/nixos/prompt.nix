# Starship prompt for ALL users, root too (root name dark red)
# Left: OS icon, user, dir; right: repo + project info; 2nd line: arrow
_:

{
  programs.starship = {
    enable = true;
    settings = {
      add_newline = true;
      format = "$os$username$directory$fill$git_branch$git_commit$git_state$git_metrics$git_status$nix_shell$package$python$nodejs$rust$golang$docker_context$kubernetes$cmd_duration$jobs$line_break$character";
      fill.symbol = " ";

      os = {
        disabled = false;
        format = "[$symbol ]($style)";
        style = "bold #00C8D7";
        symbols.NixOS = "󱄅";
      };
      username = {
        show_always = true;
        format = "[$user ]($style)";
        style_user = "bold #E83E70";
        style_root = "bold #B32D2D";
      };
      directory = {
        format = "[$path]($style)[$read_only]($read_only_style)";
        style = "bold #FDEF03";
        read_only = " ";
        read_only_style = "#FDEF03";
        truncation_length = 1;
        truncation_symbol = "";
      };

      # Repo: branch, detached commit, rebase/merge state, diff lines, file status
      git_branch = {
        format = "[$symbol$branch(:$remote_branch)]($style) ";
        symbol = " ";
        style = "bold #9D6DFF";
      };
      git_commit = {
        format = "[ $hash$tag]($style) ";
        style = "#9D6DFF";
      };
      git_state = {
        format = "[$state( $progress_current/$progress_total)]($style) ";
        style = "bold #D7A23A";
      };
      git_metrics = {
        disabled = false;
        format = "([+$added]($added_style) )([-$deleted]($deleted_style) )";
        added_style = "#89D36A";
        deleted_style = "#E64572";
      };
      git_status = {
        format = "([$all_status$ahead_behind]($style) )";
        style = "#D7A23A";
      };

      # Project: nix shell, package version, languages, containers
      nix_shell = {
        format = "[$symbol$state]($style) ";
        symbol = " ";
        style = "#4F8FFF";
      };
      package = {
        format = "[$symbol$version]($style) ";
        symbol = "󰏗 ";
        style = "#D7A23A";
      };
      python = {
        format = "[$symbol$version( $virtualenv)]($style) ";
        symbol = "󰌠 ";
        style = "#00AFAF";
        # ONLY inside a virtualenv
        detect_extensions = [ ];
        detect_files = [ ];
      };
      nodejs = {
        format = "[$symbol$version]($style) ";
        symbol = "󰎙 ";
        style = "#89D36A";
      };
      rust = {
        format = "[$symbol$version]($style) ";
        symbol = "󱘗 ";
        style = "#E64572";
      };
      golang = {
        format = "[$symbol$version]($style) ";
        symbol = "󰟓 ";
        style = "#43C9FF";
      };
      docker_context = {
        format = "[$symbol$context]($style) ";
        symbol = " ";
        style = "#4F8FFF";
      };
      kubernetes = {
        disabled = false;
        format = "[󱃾 $context]($style) ";
        style = "#326CE5";
      };

      cmd_duration = {
        format = "[ $duration]($style) ";
        style = "#C4A000";
        min_time = 3000;
      };
      jobs = {
        format = "[$symbol $number]($style) ";
        symbol = "";
        style = "#4E9A06";
      };

      character = {
        success_symbol = "[❯](#5FD700)";
        error_symbol = "[❯](#FF0000)";
        vimcmd_symbol = "[❮](#5FD700)";
        vimcmd_replace_one_symbol = "[▶](#5FD700)";
        vimcmd_replace_symbol = "[▶](#5FD700)";
        vimcmd_visual_symbol = "[V](#5FD700)";
      };
    };
  };
}
