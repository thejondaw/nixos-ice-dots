{ pkgs, ... }:

{
  home.packages = [ pkgs.fzf ];

  programs.vim = {
    enable = true;
    defaultEditor = true;

    settings = {
      number = true;
      ignorecase = true;
      smartcase = true;
      expandtab = true;
      tabstop = 2;
      shiftwidth = 2;
      mouse = "a";
    };

    plugins = with pkgs.vimPlugins; [
      vim-sensible

      # Git
      vim-fugitive # :G status/diff/blame
      vim-gitgutter # Diff signs

      # Navigation
      vim-vinegar # "-" jumps into netrw
      fzf-vim # :Files, :Buffers, :Rg

      # Editing
      vim-commentary # gcc / gc{motion} toggle comments
      vim-surround # cs/ys/ds quotes and brackets
      auto-pairs # Auto-close brackets and quotes

      # Diagnostics + syntax, no Node LSP
      ale # Async lint/fix with linters on PATH
      vim-polyglot # Syntax/indent vim lacks

      # Statusline in terminal colors (Noctalia via kitty)
      vim-airline
      vim-airline-themes
    ];

    extraConfig = ''
      " terminal 16 colors = noctalia palette
      set notermguicolors background=dark
      colorscheme default
      let g:airline_theme='term'
      let g:airline_powerline_fonts = 1

      " ALE: don't lint on every keystroke, keep it quiet unless there's something to say
      let g:ale_lint_on_text_changed = 'never'
      let g:ale_lint_on_enter = 0
      let g:ale_sign_column_always = 1
    '';
  };
}
