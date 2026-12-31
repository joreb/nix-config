#!/usr/bin/env bash
set -euo pipefail

# Day-to-day sync script for applying Home Manager and Homebrew changes.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

BREW_PREFIX="${HOMEBREW_PREFIX:-/home/linuxbrew/.linuxbrew}"
PROFILE=""
DO_UPDATE=false
SKIP_BREW=false
CLEANUP_BREW=false

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]

Options:
  -p, --profile NAME   Flake homeConfiguration name (default: current username@arch-linux)
  -u, --update         Update flake.lock and Homebrew taps before syncing
  --skip-brew          Only apply Home Manager; skip Homebrew bundle
  --cleanup-brew       Uninstall Homebrew formulae not declared in brew/Brewfile
  -h, --help           Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -p|--profile)
      PROFILE="$2"
      shift 2
      ;;
    -u|--update)
      DO_UPDATE=true
      shift
      ;;
    --skip-brew)
      SKIP_BREW=true
      shift
      ;;
    --cleanup-brew)
      CLEANUP_BREW=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

log() {
  printf '\n==> %s\n' "$*"
}

detect_system() {
  case "$(uname -m)" in
    x86_64|amd64) echo "x86_64-linux" ;;
    aarch64|arm64) echo "aarch64-linux" ;;
    *)
      echo "Unsupported architecture: $(uname -m)" >&2
      exit 1
      ;;
  esac
}

if [[ -z "$PROFILE" ]]; then
  PROFILE="${USER}@$(detect_system)"
fi

cd "$REPO_ROOT"

# Ensure multi-user Nix daemon environment is loaded in this shell
if [[ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
  # shellcheck disable=SC1091
  . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
elif [[ -e /etc/profile.d/nix-daemon.sh ]]; then
  # shellcheck disable=SC1091
  . /etc/profile.d/nix-daemon.sh
fi

if [[ -S /nix/var/nix/daemon-socket/socket ]]; then
  export NIX_REMOTE="${NIX_REMOTE:-daemon}"
elif [[ -d /nix/var/nix/db && ! -w /nix/var/nix/db ]]; then
  echo "Error: Nix appears to be a multi-user install, but nix-daemon is not running." >&2
  echo "Start it with:  sudo systemctl enable --now nix-daemon.socket nix-daemon.service" >&2
  exit 1
fi

if [[ "$DO_UPDATE" == true ]]; then
  log "Updating flake.lock..."
  nix flake update
fi

log "Switching Home Manager configuration (.#${PROFILE})..."
if command -v home-manager >/dev/null 2>&1; then
  home-manager switch --flake ".#${PROFILE}" -b backup
else
  nix run home-manager -- switch --flake ".#${PROFILE}" -b backup
fi

if [[ "$SKIP_BREW" == false ]]; then
  BREW_BIN="${BREW_PREFIX}/bin/brew"
  if [[ ! -x "$BREW_BIN" ]] && command -v brew >/dev/null 2>&1; then
    BREW_BIN="$(command -v brew)"
  fi

  if [[ -x "$BREW_BIN" ]]; then
    if [[ "$DO_UPDATE" == true ]]; then
      log "Updating Homebrew metadata..."
      "$BREW_BIN" update
    fi

    log "Syncing Homebrew packages from brew/Brewfile..."
    BREW_ARGS=(bundle --file="${REPO_ROOT}/brew/Brewfile")
    if [[ "$CLEANUP_BREW" == true ]]; then
      BREW_ARGS+=(--cleanup)
    fi
    if [[ "$DO_UPDATE" == false ]]; then
      BREW_ARGS+=(--no-upgrade)
    fi
    "$BREW_BIN" "${BREW_ARGS[@]}"
  else
    echo "Homebrew not installed; skipping Brewfile sync."
  fi
fi

log "Sync complete."
