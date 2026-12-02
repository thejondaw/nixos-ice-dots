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
    # Commits signed with the SSH Key (Add it on GitHub as a Signing Key)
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
