{
  user,
  ...
}:
{
  programs.git = {
    enable = true;

    settings = {
      user = {
        name = user.gitName;
        email = user.gitEmail;
      };

      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      fetch.prune = true;
      merge.conflictstyle = "zdiff3";
      rerere.enabled = true;
      diff.colorMoved = "default";

      alias = {
        st = "status -sb";
        co = "checkout";
        br = "branch";
        ci = "commit";
        unstage = "reset HEAD --";
        last = "log -1 HEAD";
        lg = "log --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset' --abbrev-commit";
      };
    };

    ignores = [
      "*~"
      "*.swp"
      ".DS_Store"
      ".direnv/"
      ".envrc.local"
      "result"
      "result-*"
    ];
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      navigate = true;
      line-numbers = true;
      side-by-side = false;
    };
  };

  # Declaratively wire `gh` as Git's credential helper so `git push`/`git clone`
  # use your `gh auth login` token without needing `gh` to edit read-only git/config.
  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
  };
}
