{
  config,
  lib,
  pkgs,
  narayam-config,
  ...
}:
let
  cfg = config.my.agents;

  ollamaPkg =
    {
      cpu = pkgs.ollama;
      vulkan = pkgs.ollama-vulkan;
      rocm = pkgs.ollama-rocm;
      cuda = pkgs.ollama-cuda;
    }
    .${cfg.ollamaAcceleration};

  agentDisplayScript = pkgs.writeShellScriptBin "agent-display" ''
    set -euo pipefail

    DISPLAY_NUM="${cfg.display}"
    RESOLUTION="${cfg.resolution}"
    VNC_PORT="${toString cfg.vncPort}"
    ENABLE_VNC="${if cfg.enableVnc then "true" else "false"}"
    STATE_DIR="''${XDG_RUNTIME_DIR:-/tmp}/agent-display"
    mkdir -p "$STATE_DIR"

    XVFB_PID_FILE="$STATE_DIR/xvfb.pid"
    OB_PID_FILE="$STATE_DIR/openbox.pid"
    VNC_PID_FILE="$STATE_DIR/x11vnc.pid"

    is_running() {
      [ -f "$1" ] && kill -0 "$(cat "$1")" 2>/dev/null
    }

    stop_proc() {
      if is_running "$1"; then
        kill "$(cat "$1")" 2>/dev/null || true
      fi
      rm -f "$1"
    }

    start_display() {
      if is_running "$XVFB_PID_FILE"; then
        echo "agent-display is already running on DISPLAY=$DISPLAY_NUM"
        return 0
      fi

      echo "Starting isolated X11 agent display ($DISPLAY_NUM, $RESOLUTION)..."
      ${pkgs.xorg-server}/bin/Xvfb "$DISPLAY_NUM" \
        -screen 0 "$RESOLUTION" \
        -ac +extension GLX +render -noreset \
        >"$STATE_DIR/xvfb.log" 2>&1 &
      echo $! > "$XVFB_PID_FILE"
      sleep 0.5

      DISPLAY="$DISPLAY_NUM" ${pkgs.openbox}/bin/openbox \
        >"$STATE_DIR/openbox.log" 2>&1 &
      echo $! > "$OB_PID_FILE"

      if [ "$ENABLE_VNC" = "true" ]; then
        # Bound strictly to 127.0.0.1 (localhost only) so you can watch/intervene safely
        ${pkgs.x11vnc}/bin/x11vnc \
          -display "$DISPLAY_NUM" \
          -localhost \
          -rfbport "$VNC_PORT" \
          -forever -shared -nopw -quiet \
          >"$STATE_DIR/x11vnc.log" 2>&1 &
        echo $! > "$VNC_PID_FILE"
      fi

      echo "Ready!"
      echo "  Export for GUI bots:  export DISPLAY=$DISPLAY_NUM"
      echo "  Run a bot directly:   agent-display run <command...>"
      if [ "$ENABLE_VNC" = "true" ]; then
        echo "  Watch live (local):   agent-display view  (127.0.0.1:$VNC_PORT)"
      fi
    }

    stop_display() {
      echo "Stopping agent-display ($DISPLAY_NUM)..."
      stop_proc "$VNC_PID_FILE"
      stop_proc "$OB_PID_FILE"
      stop_proc "$XVFB_PID_FILE"
      echo "Stopped."
    }

    status_display() {
      echo "DISPLAY=$DISPLAY_NUM ($RESOLUTION)"
      printf "  Xvfb:    %s\n" "$(is_running "$XVFB_PID_FILE" && echo "running (pid $(cat "$XVFB_PID_FILE"))" || echo "stopped")"
      printf "  Openbox: %s\n" "$(is_running "$OB_PID_FILE" && echo "running (pid $(cat "$OB_PID_FILE"))" || echo "stopped")"
      if [ "$ENABLE_VNC" = "true" ]; then
        printf "  x11vnc:  %s\n" "$(is_running "$VNC_PID_FILE" && echo "running on 127.0.0.1:$VNC_PORT (pid $(cat "$VNC_PID_FILE"))" || echo "stopped")"
      fi
    }

    case "''${1:-status}" in
      start)
        start_display
        ;;
      stop)
        stop_display
        ;;
      restart)
        stop_display
        start_display
        ;;
      status)
        status_display
        ;;
      run)
        shift
        if [ $# -eq 0 ]; then
          echo "Usage: agent-display run <command...>" >&2
          exit 1
        fi
        if ! is_running "$XVFB_PID_FILE"; then
          start_display
        fi
        exec env DISPLAY="$DISPLAY_NUM" "$@"
        ;;
      view)
        if ! is_running "$VNC_PID_FILE"; then
          echo "VNC server is not running. Start it with: agent-display start" >&2
          exit 1
        fi
        exec ${pkgs.tigervnc}/bin/vncviewer "127.0.0.1:$VNC_PORT"
        ;;
      *)
        echo "Usage: agent-display {start|stop|restart|status|run <cmd...>|view}" >&2
        exit 1
        ;;
    esac
  '';

  paperclipCli = pkgs.writeShellScriptBin "paperclip" ''
    set -euo pipefail
    WORK_DIR="${cfg.paperclip.workDir}"
    export NARAYAM_DIR="''${NARAYAM_DIR:-${cfg.paperclip.forkDir}}"
    export PAPERCLIP_FORK_DIR="''${PAPERCLIP_FORK_DIR:-$NARAYAM_DIR}"
    LAUNCHER="$WORK_DIR/narayam.sh"
    [ -x "$LAUNCHER" ] || LAUNCHER="$WORK_DIR/paperclip.sh"
    if [ ! -x "$LAUNCHER" ]; then
      echo "Narayam workspace not initialized at $WORK_DIR. Run: narayam-up" >&2
      exit 1
    fi
    exec "$LAUNCHER" "$@"
  '';

  paperclipUpScript = pkgs.writeShellScriptBin "paperclip-up" ''
    set -euo pipefail
    WORK_DIR="${cfg.paperclip.workDir}"
    REPO_URL="${cfg.paperclip.repoUrl}"
    FORK_DIR="${cfg.paperclip.forkDir}"
    FORK_URL="${cfg.paperclip.forkRepoUrl}"
    FORK_BRANCH="${cfg.paperclip.forkBranch}"
    export NARAYAM_DIR="''${NARAYAM_DIR:-$FORK_DIR}"
    export PAPERCLIP_FORK_DIR="''${PAPERCLIP_FORK_DIR:-$NARAYAM_DIR}"

    if [ ! -d "$WORK_DIR" ]; then
      echo "==> Cloning $REPO_URL into $WORK_DIR..."
      mkdir -p "$(dirname "$WORK_DIR")"
      ${pkgs.git}/bin/git clone "$REPO_URL" "$WORK_DIR"
    fi

    if [ "${if cfg.paperclip.useFork then "true" else "false"}" = "true" ]; then
      if [ ! -d "$FORK_DIR" ]; then
        echo "==> Cloning Narayam ($FORK_URL @ $FORK_BRANCH) into $FORK_DIR..."
        mkdir -p "$(dirname "$FORK_DIR")"
        ${pkgs.git}/bin/git clone --depth 1 -b "$FORK_BRANCH" "$FORK_URL" "$FORK_DIR"
      fi
      if [ ! -d "$FORK_DIR/ui/dist" ] || [ ! -f "$FORK_DIR/server/node_modules/tsx/dist/cli.mjs" ]; then
        echo "==> Building Narayam fork in $FORK_DIR..."
        (cd "$FORK_DIR" && ${pkgs.pnpm}/bin/pnpm install && ${pkgs.pnpm}/bin/pnpm build)
      fi
    fi

    cd "$WORK_DIR"

    if [ ! -x "$WORK_DIR/node_modules/.bin/paperclipai" ] && [ ! -f "$FORK_DIR/server/node_modules/tsx/dist/cli.mjs" ]; then
      echo "==> Installing workspace dependencies with pnpm..."
      ${pkgs.pnpm}/bin/pnpm install
    fi

    if [ ! -f "$WORK_DIR/.env" ] && [ -f "$WORK_DIR/.env.example" ]; then
      echo "==> Creating .env from .env.example..."
      cp -n "$WORK_DIR/.env.example" "$WORK_DIR/.env"
    fi

    LAUNCHER="$WORK_DIR/narayam.sh"
    [ -x "$LAUNCHER" ] || LAUNCHER="$WORK_DIR/paperclip.sh"

    if [ ! -d "$WORK_DIR/data" ]; then
      echo "==> Running first-time Narayam onboarding..."
      "$LAUNCHER" onboard --yes
    fi

    if [ $# -eq 0 ]; then
      echo "==> Starting Narayam local server..."
      exec "$LAUNCHER" run
    else
      exec "$LAUNCHER" "$@"
    fi
  '';

  narayamCli = pkgs.writeShellScriptBin "narayam" ''
    exec ${paperclipCli}/bin/paperclip "$@"
  '';

  narayamUpScript = pkgs.writeShellScriptBin "narayam-up" ''
    exec ${paperclipUpScript}/bin/paperclip-up "$@"
  '';
in
{
  options.my.agents = {
    enable = lib.mkEnableOption "Paperclip AI runtime and isolated X11 virtual display for GUI bots";

    paperclip = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Wire joreb/narayam-config (OpenCode config, CLI wrappers, optional user service).";
      };

      repoUrl = lib.mkOption {
        type = lib.types.str;
        default = "https://github.com/joreb/narayam-config.git";
        description = "Git URL cloned by narayam-up when bootstrapping on a new machine.";
      };

      workDir = lib.mkOption {
        type = lib.types.str;
        default = "${config.home.homeDirectory}/Github/narayam-config";
        description = "Local directory containing the narayam-config workspace.";
      };

      useFork = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Run Narayam (Ezhuthachan-Industries/narayam, lazy-loaded Paperclip fork) instead of npm paperclipai.";
      };

      forkRepoUrl = lib.mkOption {
        type = lib.types.str;
        default = "https://github.com/Ezhuthachan-Industries/narayam.git";
        description = "Git URL of the Narayam (Paperclip fork) repository.";
      };

      forkBranch = lib.mkOption {
        type = lib.types.str;
        default = "custom-slim";
        description = "Branch checked out in the Narayam repository.";
      };

      forkDir = lib.mkOption {
        type = lib.types.str;
        default = "${config.home.homeDirectory}/Github/narayam";
        description = "Local directory containing the cloned Ezhuthachan-Industries/narayam repository.";
      };

      enableService = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          Enable a systemd user service (`paperclip.service`) to auto-start Paperclip on login.
          Turn on after running `paperclip-up` once so `node_modules/` and `.env` exist.
        '';
      };
    };

    display = lib.mkOption {
      type = lib.types.str;
      default = ":99";
      description = "X11 display number used by agent-display for headless GUI bots.";
    };

    resolution = lib.mkOption {
      type = lib.types.str;
      default = "1920x1080x24";
      description = "Virtual screen geometry (WxHxDepth) for Xvfb.";
    };

    enableVnc = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Expose the virtual X11 display on 127.0.0.1 via x11vnc so you can watch bots live.";
    };

    vncPort = lib.mkOption {
      type = lib.types.port;
      default = 5900;
      description = "Localhost TCP port for x11vnc.";
    };

    installChromium = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Nix Chromium for Playwright/browser agents (optional; ~400 MB).";
    };

    enableOllama = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install Ollama CLI & local LLM server via Nix (no official Flathub package exists).";
    };

    ollamaAcceleration = lib.mkOption {
      type = lib.types.enum [
        "cpu"
        "vulkan"
        "rocm"
        "cuda"
      ];
      default = "cpu";
      description = ''
        GPU backend for Nix Ollama: "cpu" (fast binary cache), "vulkan" (portable AMD/Intel/NVIDIA),
        "rocm" (AMD), or "cuda" (NVIDIA).
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages =
      with pkgs;
      [
        # Paperclip AI & modern agent runtimes
        nodejs_24
        pnpm
        python3
        uv
        qwen-code

        # Isolated headless X11 GUI-bot stack (~30 MB RAM when active, 0 MB when stopped)
        xorg-server # Provides Xvfb
        openbox
        xdotool
        wmctrl
        maim
        xclip
        socat

        # Convenience CLI helpers
        agentDisplayScript
      ]
      ++ lib.optionals cfg.paperclip.enable [
        paperclipCli
        paperclipUpScript
        narayamCli
        narayamUpScript
      ]
      ++ lib.optional cfg.enableOllama ollamaPkg
      ++ lib.optionals cfg.enableVnc [
        x11vnc
        tigervnc # Provides vncviewer to observe the virtual bot display
      ]
      ++ lib.optional cfg.installChromium chromium;

    # Link OpenCode config directly from the pinned github:joreb/narayam-config flake input
    xdg.configFile."opencode/opencode.json" = lib.mkIf cfg.paperclip.enable {
      source = "${narayam-config}/config/opencode.json";
    };

    home.sessionVariables =
      (lib.optionalAttrs cfg.paperclip.enable {
        OPENCODE_CONFIG = "${config.xdg.configHome}/opencode/opencode.json";
        OPENCODE_ALLOW_ALL_MODELS = "true";
        OLLAMA_HOST = "http://127.0.0.1:11434";
        NARAYAM_DIR = cfg.paperclip.forkDir;
        PAPERCLIP_FORK_DIR = cfg.paperclip.forkDir;
      })
      // (lib.optionalAttrs cfg.installChromium {
        PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH = "${pkgs.chromium}/bin/chromium";
      });

    # Optional systemd user service for Narayam (enable after `narayam-up` initializes workspace)
    systemd.user.services.paperclip = lib.mkIf (cfg.paperclip.enable && cfg.paperclip.enableService) {
      Unit = {
        Description = "Narayam Local Server (joreb/narayam-config)";
        After = [ "network-online.target" ];
      };
      Service = {
        Type = "simple";
        WorkingDirectory = cfg.paperclip.workDir;
        Environment = [
          "PATH=${pkgs.nodejs_24}/bin:${pkgs.pnpm}/bin:${pkgs.git}/bin:${pkgs.curl}/bin:${pkgs.coreutils}/bin:${pkgs.bash}/bin:/usr/bin:/bin"
          "OPENCODE_CONFIG=${config.xdg.configHome}/opencode/opencode.json"
          "OPENCODE_ALLOW_ALL_MODELS=true"
          "OLLAMA_HOST=http://127.0.0.1:11434"
          "NARAYAM_DIR=${cfg.paperclip.forkDir}"
          "PAPERCLIP_FORK_DIR=${cfg.paperclip.forkDir}"
        ];
        ExecStart = "${cfg.paperclip.workDir}/narayam.sh run";
        Restart = "on-failure";
        RestartSec = "5s";
      };
      Install = {
        WantedBy = [ "default.target" ];
      };
    };
  };
}
