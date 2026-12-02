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
      vim-gitgutter # diff signs in the sign column

      # Navigation
      vim-vinegar # adds "-" to jump into netrw, nothing else changes
      fzf-vim # :Files, :Buffers, :Rg (uses the fzf binary above)

      # Editing
      vim-commentary # gcc / gc{motion} to toggle comments
      vim-surround # cs/ys/ds for quotes and brackets
      auto-pairs # auto-close brackets and quotes

      # Diagnostics and syntax, without a Node-based LSP client
      ale # async lint/fix using whatever linters are on PATH
      vim-polyglot # syntax/indent for languages vim doesn't ship

      # statusline in terminal colors (noctalia palette via kitty)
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
