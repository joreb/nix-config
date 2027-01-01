#!/usr/bin/env bash
set -euo pipefail

# Reproducible Linux bootstrap script for Nix Flakes + Home Manager + Homebrew.
# Safe to run on a fresh Linux machine (x86_64 or aarch64) to transfer your setup.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

BREW_PREFIX="${HOMEBREW_PREFIX:-/home/linuxbrew/.linuxbrew}"
PROFILE=""
SKIP_BREW=false
CLEANUP_BREW=false

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]

Options:
  -p, --profile NAME   Flake homeConfiguration name (default: current username or user@arch-linux)
  --skip-brew          Skip Homebrew installation and Brewfile sync
  --cleanup-brew       Remove Homebrew packages not listed in brew/Brewfile
  -h, --help           Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -p|--profile)
      PROFILE="$2"
      shift 2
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

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "This bootstrap script is configured for Linux only." >&2
  exit 1
fi

for cmd in curl git; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing required command: $cmd. Install it with your distro package manager first." >&2
    exit 1
  fi
done

if ! command -v flatpak >/dev/null 2>&1; then
  echo "Note: 'flatpak' is not installed on the host yet."
  echo "      Install it via your distro (e.g. 'sudo pacman -S flatpak' on CachyOS/Arch)"
  echo "      so nix-flatpak can manage GUI desktop apps cleanly."
fi

SYSTEM="$(detect_system)"
if [[ -z "$PROFILE" ]]; then
  PROFILE="${USER}@${SYSTEM}"
fi

# 1. Install Nix if missing
if ! command -v nix >/dev/null 2>&1; then
  log "Installing Nix (multi-user daemon)..."
  sh <(curl -fsSL https://nixos.org/nix/install) --daemon
fi

# Load Nix into the current shell session if not already on PATH
if ! command -v nix >/dev/null 2>&1; then
  if [[ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
    # shellcheck disable=SC1091
    . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
  elif [[ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]]; then
    # shellcheck disable=SC1091
    . "$HOME/.nix-profile/etc/profile.d/nix.sh"
  fi
fi

if ! command -v nix >/dev/null 2>&1; then
  echo "Nix was installed, but 'nix' is not in PATH yet. Open a new shell and re-run this script." >&2
  exit 1
fi

# 2. Ensure flakes are enabled for the current user
NIX_CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nix"
NIX_CONF_FILE="${NIX_CONF_DIR}/nix.conf"
mkdir -p "$NIX_CONF_DIR"
if ! grep -qs "experimental-features" "$NIX_CONF_FILE" 2>/dev/null; then
  log "Enabling Nix flakes in ${NIX_CONF_FILE}..."
  printf 'experimental-features = nix-command flakes\n' >> "$NIX_CONF_FILE"
fi

# 3. Install Homebrew on Linux if missing
if [[ "$SKIP_BREW" == false ]]; then
  if [[ ! -x "${BREW_PREFIX}/bin/brew" ]] && ! command -v brew >/dev/null 2>&1; then
    log "Installing Homebrew on Linux..."
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
fi

# 4. Apply Home Manager flake
log "Applying Home Manager configuration (.#${PROFILE})..."
cd "$REPO_ROOT"
nix --extra-experimental-features "nix-command flakes" \
  run home-manager -- switch --flake ".#${PROFILE}" -b backup

# 5. Sync Homebrew Brewfile
if [[ "$SKIP_BREW" == false ]]; then
  BREW_BIN="${BREW_PREFIX}/bin/brew"
  if [[ ! -x "$BREW_BIN" ]] && command -v brew >/dev/null 2>&1; then
    BREW_BIN="$(command -v brew)"
  fi

  if [[ -x "$BREW_BIN" ]]; then
    log "Syncing Homebrew packages from brew/Brewfile..."
    BREW_ARGS=(bundle --file="${REPO_ROOT}/brew/Brewfile")
    if [[ "$CLEANUP_BREW" == true ]]; then
      BREW_ARGS+=(--cleanup)
    fi
    "$BREW_BIN" "${BREW_ARGS[@]}"
  else
    echo "Warning: Homebrew binary not found; skipped Brewfile sync." >&2
  fi
fi

# 6. Install Google Antigravity CLI (`agy`) if missing (no official Flathub package)
if ! command -v agy >/dev/null 2>&1 && [[ ! -x "$HOME/.gemini/antigravity-cli/bin/agy" ]]; then
  log "Installing Google Antigravity CLI (agy)..."
  curl -fsSL https://antigravity.google/cli/install.sh | bash
fi

# 7. Install Ollama via official prebuilt Linux installer (auto-detects NVIDIA/AMD GPU, no compiling)
if ! command -v ollama >/dev/null 2>&1; then
  log "Installing Ollama (official prebuilt GPU-aware installer)..."
  curl -fsSL https://ollama.com/install.sh | sh
fi

# 8. Install Tailscale daemon (`tailscaled`) + CLI via official installer (requires root TUN daemon)
if ! command -v tailscale >/dev/null 2>&1; then
  log "Installing Tailscale..."
  curl -fsSL https://tailscale.com/install.sh | sh
  sudo systemctl enable --now tailscaled || true
  sudo tailscale set --operator="$USER" || true
fi

log "Bootstrap complete!"
cat <<EOF

Next steps:
  1. Restart your terminal (or run: exec zsh) to load your new shell environment.
  2. Optional: make Nix-managed zsh your default login shell:
       echo "\$HOME/.nix-profile/bin/zsh" | sudo tee -a /etc/shells
       chsh -s "\$HOME/.nix-profile/bin/zsh"
  3. Commit any generated flake.lock so future transfers reproduce the exact same versions.
EOF
