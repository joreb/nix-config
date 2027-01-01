{
  config,
  ...
}:
let
  commonAliases = {
    ll = "eza -la --icons --git";
    la = "eza -a --icons";
    lt = "eza --tree --level=2 --icons";
    cat = "bat --paging=never";
    lg = "lazygit";
    g = "git";
    gs = "git status -sb";
    v = "nvim";
  };
in
{
  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    PAGER = "less -FRX";
    RIPGREP_CONFIG_PATH = "${config.xdg.configHome}/ripgrep/ripgreprc";
  };

  # Ensure rustup (~/.cargo/bin), uv (~/.local/bin), Blood (~/.blood/bin), narayam-memory, and Antigravity CLI (`agy`) are on PATH
  home.sessionPath = [
    "$HOME/Github/narayam-memory/target/release"
    "$HOME/.gemini/antigravity-cli/bin"
    "$HOME/.blood/bin"
    "$HOME/.cargo/bin"
    "$HOME/.local/bin"
  ];

  programs.zsh = {
    enable = true;
    dotDir = "${config.xdg.configHome}/zsh";
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    history = {
      size = 50000;
      save = 50000;
      path = "${config.xdg.dataHome}/zsh/history";
      ignoreDups = true;
      ignoreAllDups = true;
      ignoreSpace = true;
      share = true;
    };

    shellAliases = commonAliases;

    initContent = ''
      # Word navigation and history search keybindings
      bindkey '^[[1;5C' forward-word
      bindkey '^[[1;5D' backward-word
      bindkey '^[[A' history-search-backward
      bindkey '^[[B' history-search-forward
    '';
  };

  # Also configure Bash and Fish so your aliases and tools work across all three shells.
  programs.bash = {
    enable = true;
    enableCompletion = true;
    historyControl = [
      "ignoredups"
      "ignorespace"
    ];
    shellAliases = commonAliases;
  };

  programs.fish = {
    enable = true;
    shellAliases = commonAliases;
    interactiveShellInit = ''
      set -g fish_greeting
      fish_add_path --prepend "$HOME/Github/narayam-memory/target/release" "$HOME/.gemini/antigravity-cli/bin" "$HOME/.blood/bin" "$HOME/.cargo/bin" "$HOME/.local/bin"
    '';
  };

  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
    settings = {
      add_newline = true;
      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
      };
      directory = {
        truncation_length = 4;
        truncate_to_repo = true;
      };
      nix_shell = {
        disabled = false;
        format = "via [❄️ $state](bold blue) ";
      };
    };
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
    defaultCommand = "fd --type f --hidden --follow --exclude .git";
    fileWidget.command = "fd --type f --hidden --follow --exclude .git";
    changeDirWidget.command = "fd --type d --hidden --follow --exclude .git";
  };

  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
  };

  programs.eza = {
    enable = true;
    enableZshIntegration = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
    icons = "auto";
    git = true;
  };

  programs.bat = {
    enable = true;
    config = {
      theme = "TwoDark";
      style = "numbers,changes,header";
    };
  };

  # Per-project reproducible dev environments via flake.nix + .envrc (`use flake`)
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    enableBashIntegration = true;
    nix-direnv.enable = true;
  };
}
