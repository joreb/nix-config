#!/usr/bin/env bash
set -euo pipefail

# Installs a system-wide X11 session entry so display managers (SDDM, LightDM, Ly)
# list "Openbox (KDE-Light / Nix)" on the login screen.

SESSION_FILE="/usr/share/xsessions/openbox-kde-nix.desktop"
EXEC_PATH=""

for candidate in \
  "$HOME/.nix-profile/bin/openbox-nix-session" \
  "$HOME/.local/state/nix/profiles/home-manager/home-path/bin/openbox-nix-session"
do
  if [[ -x "$candidate" ]]; then
    EXEC_PATH="$candidate"
    break
  fi
done

if [[ -z "$EXEC_PATH" ]]; then
  EXEC_PATH="$HOME/.nix-profile/bin/openbox-nix-session"
  echo "Note: openbox-nix-session not found yet; writing path $EXEC_PATH (run 'make switch' first)."
fi

echo "Installing display manager session entry at ${SESSION_FILE} (requires sudo)..."
sudo tee "$SESSION_FILE" >/dev/null <<EOF
[Desktop Entry]
Name=Openbox (KDE-Light / Nix)
Comment=Lightweight KDE Breeze-inspired Openbox desktop managed by Home Manager
Exec=${EXEC_PATH}
Type=Application
DesktopNames=Openbox
EOF

echo "Done! Log out and select 'Openbox (KDE-Light / Nix)' in your display manager (SDDM/LightDM)."
