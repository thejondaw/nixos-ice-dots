{ config, gitIdentity, ... }:

{
  programs.git = {
    enable = true;
    settings = {
      user = { inherit (gitIdentity) name email; };
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
    };
    # Commits signed with SSH key (add on GitHub as Signing Key)
    signing = {
      format = "ssh";
      key = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";
      signByDefault = true;
    };
    ignores = [ "**/.claude/settings.local.json" ];
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
  };
}
