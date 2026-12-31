{
  config,
  lib,
  ...
}:
let
  cfg = config.my.homebrew;

  pathSnippet =
    if cfg.priority == "before-nix" then
      ''
        case ":$PATH:" in
          *":${cfg.prefix}/bin:"*) ;;
          *) export PATH="${cfg.prefix}/bin:${cfg.prefix}/sbin:$PATH" ;;
        esac
      ''
    else
      ''
        case ":$PATH:" in
          *":${cfg.prefix}/bin:"*) ;;
          *) export PATH="$PATH:${cfg.prefix}/bin:${cfg.prefix}/sbin" ;;
        esac
      '';

  shellInit = ''
    if [ -d "${cfg.prefix}" ]; then
      export HOMEBREW_PREFIX="${cfg.prefix}"
      export HOMEBREW_CELLAR="${cfg.prefix}/Cellar"
      export HOMEBREW_REPOSITORY="${cfg.prefix}/Homebrew"
      ${pathSnippet}
      export MANPATH="''${MANPATH:-}:${cfg.prefix}/share/man"
      export INFOPATH="''${INFOPATH:-}:${cfg.prefix}/share/info"
    fi
  '';
in
{
  options.my.homebrew = {
    enable = lib.mkEnableOption "declarative Homebrew (Linuxbrew) integration";

    prefix = lib.mkOption {
      type = lib.types.str;
      default = "/home/linuxbrew/.linuxbrew";
      description = "Installation prefix for Homebrew on Linux.";
    };

    brewfile = lib.mkOption {
      type = lib.types.path;
      default = ../brew/Brewfile;
      description = "Path to the declarative Brewfile managed by Home Manager.";
    };

    priority = lib.mkOption {
      type = lib.types.enum [
        "after-nix"
        "before-nix"
      ];
      default = "after-nix";
      description = ''
        Whether Homebrew binaries appear after Nix binaries in PATH (recommended,
        so Nix remains the reproducible source of truth) or before them.
      '';
    };

    autoSync = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Automatically run `brew bundle` during `home-manager switch`.
        Disabled by default so switches remain fast and work offline; use
        `make brew-sync` or `./scripts/sync.sh` when disabled.
      '';
    };

    cleanup = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Pass `--cleanup` to `brew bundle` when autoSync is enabled, uninstalling
        any Homebrew formulae not listed in the Brewfile.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    # Link the declarative Brewfile into ~/.config/homebrew/Brewfile
    xdg.configFile."homebrew/Brewfile".source = cfg.brewfile;

    home.sessionVariables = {
      HOMEBREW_NO_ANALYTICS = "1";
      HOMEBREW_NO_AUTO_UPDATE = "1";
      HOMEBREW_BUNDLE_FILE = "${config.xdg.configHome}/homebrew/Brewfile";
    };

    programs.zsh.initContent = lib.mkOrder 550 ''
      ${shellInit}
      if [ -d "${cfg.prefix}/share/zsh/site-functions" ]; then
        fpath=("${cfg.prefix}/share/zsh/site-functions" $fpath)
      fi
    '';

    programs.bash.initExtra = shellInit;

    programs.fish.interactiveShellInit = ''
      if test -d "${cfg.prefix}"
        set -gx HOMEBREW_PREFIX "${cfg.prefix}"
        set -gx HOMEBREW_CELLAR "${cfg.prefix}/Cellar"
        set -gx HOMEBREW_REPOSITORY "${cfg.prefix}/Homebrew"
        ${
          if cfg.priority == "before-nix" then
            ''fish_add_path --prepend "${cfg.prefix}/bin" "${cfg.prefix}/sbin"''
          else
            ''fish_add_path --append "${cfg.prefix}/bin" "${cfg.prefix}/sbin"''
        }
      end
    '';

    home.activation.syncHomebrew = lib.mkIf cfg.autoSync (
      lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        BREW_BIN="${cfg.prefix}/bin/brew"
        if [ -x "$BREW_BIN" ]; then
          echo "Syncing Homebrew packages from ${config.xdg.configHome}/homebrew/Brewfile..."
          run "$BREW_BIN" bundle \
            --file="${config.xdg.configHome}/homebrew/Brewfile" \
            ${lib.optionalString cfg.cleanup "--cleanup"} \
            --no-upgrade
        else
          echo "Homebrew not found at $BREW_BIN; skipping Brewfile sync."
        fi
      ''
    );
  };
}
