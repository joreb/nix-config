# Nix + Homebrew Reproducible Linux Config

A modular, reproducible Linux user environment built with **Nix Flakes**, **Home Manager**, and **Homebrew (Linuxbrew)**.

## How Nix, Homebrew, and Flatpak Divide Responsibilities

| Layer | Managed by | Reproducibility | Best used for |
| --- | --- | --- | --- |
| Core CLI, dev tools, shell, git, dotfiles, agents | **Nix Flakes + Home Manager** (`flake.nix`, `home/`) | Exact pinned revisions & hashes via `flake.lock` | Shell (`fish`/`zsh`/`bash`), `git`, `neovim`, `tmux`, `direnv`, Node 24, `agent-display`, dotfiles |
| GPU-accelerated GUI desktop apps | **Declarative Flatpak (`nix-flatpak`)** (`home/apps.nix`) | Declarative Flathub app IDs & permission overrides | Browsers, VS Code/Zed, Obsidian, Vesktop, OBS, VLC, LibreOffice (no `nixGL`/Mesa issues) |
| Extra CLI formulae & third-party taps | **Homebrew on Linux** (`brew/Brewfile`) | Declarative manifest synced via `brew bundle` | Third-party taps or CLI tools not yet in `nixpkgs` |

By default, `home/homebrew.nix` places Homebrew **after** Nix in `PATH` (`priority = "after-nix"`) so Nix-pinned tools remain the primary source of truth.

## Repository Layout

```text
nix-config/
├── flake.nix              # Flake inputs, user metadata, x86_64/aarch64 Linux outputs
├── home/
│   ├── default.nix        # Main Home Manager entry point (genericLinux, XDG, nix.conf)
│   ├── packages.nix       # Nix-managed CLI & developer packages
│   ├── shell.nix          # Zsh, Bash, Starship, fzf, zoxide, eza, bat, direnv
│   ├── git.nix            # Git settings, aliases, ignores, and delta diff viewer
│   ├── dotfiles.nix       # Neovim, tmux, and raw dotfiles from dotfiles/
│   ├── homebrew.nix       # Custom Linuxbrew module (Brewfile link, PATH, optional autoSync)
│   ├── openbox.nix        # Ultra-low-RAM KDE Breeze Dark Openbox desktop + joreb/openbox-themes & addy-dclxvi themes
│   ├── agents.nix         # Narayam (Paperclip fork), qwen-code, Node 24, isolated X11 bot display
│   ├── apps.nix           # Declarative GUI desktop apps via nix-flatpak (Flathub & FlatPark) + KeePassXC Brave bridge
│   └── disks.nix          # Lightweight disk-mount TUI, GParted, and VHDX/QCOW2 mounting (`vhdx-mount`)
├── brew/
│   └── Brewfile           # Declarative Homebrew taps & formulae
├── dotfiles/              # Raw dotfiles (Openbox, Thunar, tint2, rofi, dunst, picom, sakura)
├── scripts/
│   ├── bootstrap.sh               # One-command setup on a fresh Linux machine
│   ├── sync.sh                    # Day-to-day Home Manager + Homebrew sync
│   └── install-openbox-session.sh # Register Openbox session for LightDM/SDDM
└── Makefile               # Convenience wrappers (make switch, upgrade-all, brew-dump, flatpak-dump, ...)
```

## How to Add & Modify Packages, Apps, and Settings

Adding or changing anything takes two steps: edit the right file below, then apply with `make switch`.

| What you want to add or change | File to edit | How to find the exact name |
| --- | --- | --- |
| **CLI tool, dev toolchain, or lightweight app** | `home/packages.nix` (`home.packages = [ ... ]`) | `nix search nixpkgs <name>` or [search.nixos.org](https://search.nixos.org/packages) |
| **Desktop / GPU GUI app (Flathub)** | `home/apps.nix` (`services.flatpak.packages`) | `flatpak search <name>` or [flathub.org](https://flathub.org) (use the `com.foo.Bar` App ID) |
| **Desktop GUI app (FlatPark)** | `home/apps.nix` as `{ appId = "..."; origin = "flatpark"; }` | `flatpak --user remote-ls --app flatpark \| grep -i <name>` |
| **Homebrew CLI formula** | `brew/Brewfile` (`brew "<name>"`) | `brew search <name>` |
| **Shell aliases, prompt, PATH** | `home/shell.nix` (`zsh`, `bash`, `fish`, `starship`) | Edit `commonAliases` or `home.sessionPath` |
| **Git settings & aliases** | `home/git.nix` (`programs.git.settings`, `programs.gh`) | Standard Git config keys under `settings` |
| **Openbox theme, RAM toggles, monitors** | `home/default.nix` (`my.openboxKde.*`) | Change `theme` (`"Breeze-Dark"`, `"Dracula"`, `"Nord-Openbox-theme"`, `"Arc-Darkest"`, `"Arc-Clone"`, etc.) or feature booleans |
| **Openbox keybindings, menus, panel, terminal** | `dotfiles/openbox/{rc,menu}.xml`, `dotfiles/tint2/tint2rc`, `dotfiles/sakura/sakura.conf` | Edit directly; reload with `openbox --reconfigure` |
| **New raw dotfile** | Add file to `dotfiles/` and link in `home/dotfiles.nix` | `home.file."..."` or `xdg.configFile."..."` |
| **User identity (name, email, username)** | `flake.nix` (`user = { ... };`) | Update `username`, `homeDirectory`, `gitName`, `gitEmail` |

### Apply & Save Your Changes
```bash
cd ~/Github/nix-config
git add -A                           # Required whenever you create new files (flakes ignore untracked files)
make switch                          # Applies Nix, Home Manager, Flatpaks, and Homebrew
git commit -m "Add <app>" && git push
```
> **Note:** If you edited Openbox `rc.xml` or `menu.xml`, also run `openbox --reconfigure` to reload immediately without logging out. If an update ever breaks something, roll back with `git checkout flake.lock && make switch`.

## First-Time Setup (On Your Current Machine)

1. **Customize your identity** in `flake.nix`:
   Edit the `user` block (`username`, `homeDirectory`, `gitName`, `gitEmail`).

2. **Capture existing Homebrew packages** (if you already use Linuxbrew):
   ```bash
   make brew-dump
   ```
   Review `brew/Brewfile` and move any core CLI tools you want pinned by Nix into `home/packages.nix`.

3. **Initialize Git & commit `flake.lock`**:
   > Nix Flakes only evaluate files tracked by Git inside a Git repository. Always commit `flake.lock`—that file is what guarantees another machine builds the exact same package versions.
   ```bash
   git init
   git add .
   ```

4. **Bootstrap & apply**:
   ```bash
   make bootstrap
   ```
   After `flake.lock` is generated, commit and push the repo to your Git host (GitHub, GitLab, etc.).

## Transferring Your Build to a New Linux Machine

On any Linux host (`x86_64` or `aarch64`) with `curl` and `git`:

```bash
git clone <your-repo-url> ~/Github/nix-config
cd ~/Github/nix-config
./scripts/bootstrap.sh
```

What `bootstrap.sh` does:
1. Installs Nix (multi-user daemon) if not already installed.
2. Enables `nix-command` and `flakes` in `~/.config/nix/nix.conf`.
3. Installs Homebrew on Linux (`/home/linuxbrew/.linuxbrew`) if not already installed.
4. Applies your exact Home Manager generation from `flake.lock`.
5. Installs every tap and formula declared in `brew/Brewfile`.

> **Tip:** If your username differs on the new machine, add an entry in `flake.nix` under `homeConfigurations` using `mkHome { system = "x86_64-linux"; username = "other"; homeDirectory = "/home/other"; };` and pass `--profile other`.

## Day-to-Day Commands

```bash
make switch          # Apply Home Manager changes + sync brew/Brewfile
make hm              # Apply Home Manager only (fast, works offline)
make update          # Update flake.lock + Homebrew metadata, then switch
make upgrade-all     # Update Nix flake, Homebrew, Flatpaks, rustup, agy, and Ollama
make brew-sync       # Install missing packages from brew/Brewfile
make brew-clean      # Sync brew/Brewfile and remove unlisted Homebrew packages
make brew-dump       # Export current Homebrew installs into brew/Brewfile
make flatpak-dump    # Print installed Flatpak App IDs formatted for home/apps.nix
make flatpak-update  # Update installed Flatpak apps
make agy-install     # Install/update Google Antigravity CLI (agy)
make blood-install   # Install/update Blood compiler toolchain (~/.blood/bin)
make ollama-install  # Install/update Ollama via official prebuilt GPU installer
make tailscale-install # Install/enable Tailscale VPN daemon
make narayam-up      # Bootstrap & launch Narayam (joreb/narayam-config) workspace
make check           # Validate the Nix flake and Brewfile
make fmt             # Format Nix files with nixfmt
make gc              # Clean old Nix generations and Homebrew cache
```

## Optional: Auto-Sync Homebrew Inside `home-manager switch`

By default, `my.homebrew.autoSync = false` in `home/default.nix` so `home-manager switch` stays fast and offline-safe. If you prefer a single `home-manager switch` command to also run `brew bundle`, enable it in `home/default.nix`:

```nix
my.homebrew = {
  enable = true;
  autoSync = true;
  cleanup = false; # Set true to remove unlisted Homebrew packages automatically
};
```

## KDE-Like Ultra-Low-RAM Openbox Desktop

`home/openbox.nix` recreates the KDE Plasma Breeze Dark workflow on Openbox at **~40–60 MB idle RAM** for the entire desktop shell (instead of ~800 MB+ for Plasma):

| Plasma Component | Lightweight Replacement | Approx. Idle RAM |
| --- | --- | --- |
| KWin | `openbox` + Breeze Dark theme + KWin quick-tiling | ~12 MB |
| Plasma Panel | `tint2` (bottom bar, Apps button, taskbar, tray, `%d.%m.%Y` clock) | ~12 MB |
| Kickoff / KRunner | `rofi` (`kickoff.rasi` & `krunner.rasi`) + `ksuperkey` (Super-tap) | ~2 MB |
| Dolphin / Konsole | `thunar` / `sakura` (GTK3 Breeze Dark, ~12–18 MB) | 0 MB idle |
| Network / Bluetooth / Audio | `Super+W` → `nmtui`, `Super+B` → `bluetui`, `wpctl` keys + `pavucontrol-qt` on demand | 0 MB idle |
| Plasma Notifications | `dunst` (Breeze Dark, bottom-right; optional) | ~6 MB |
| Compositor | `picom` (`xrender` backend; optional) | ~12 MB |
| Theme Daemon & Polkit | `xsettingsd` + `polkit-gnome` | ~13 MB |

### Enabling the Login Session (LightDM / SDDM / Ly)

After `make bootstrap` or `make switch`, register the X11 session entry once per machine:

```bash
make openbox-session
```

Then log out and choose **Openbox (KDE-Light / Nix)** from your display manager (or run `startx ~/.nix-profile/bin/openbox-nix-session`).

### Keybindings

- `Super` (tap) / `Alt+F1` / `Super+Space` — Kickoff-style bottom-left app menu (`rofi`)
- `Alt+Space` / `Alt+F2` — KRunner-style launcher (`rofi`)
- `Super+Return` / `Ctrl+Alt+T` — Terminal (`sakura`)
- `Ctrl+Shift+Escape` — Task Manager (`xfce4-taskmanager`)
- `Super+E` — File manager (`thunar`)
- `Super+W` — Network TUI (`nmtui`, 0 MB idle)
- `Super+B` — Bluetooth TUI (`bluetui`, 0 MB idle)
- `Super+Left` / `Super+Right` / `Super+Up` / `Super+Down` — KWin-style quick tiling / maximize / minimize
- `XF86Audio*` / `Super+PageUp` / `Super+PageDown` / `Super+M` — PipeWire/PulseAudio volume & mute
- `Super+1..4` / `Ctrl+Alt+Left/Right` — Switch virtual desktops
- `Super+D` — Show desktop
- `Super+L` — Lock screen
- `Print` / `Shift+Print` — Full / area screenshot (saved + copied to clipboard)

### Tuning RAM & Monitors

In `home/default.nix` under `my.openboxKde`:
- Set `enableCompositor = false;` to disable `picom` (~12 MB less RAM, ~40–45 MB total idle).
- Set `enableNotifications = false;` or `enableSuperTap = false;` to trim another ~8 MB.
- Set `enableAudioTray = true;` if you want a `volumeicon` tray applet.
- Adjust or clear (`null`) `monitorCommand` when transferring to a different monitor layout.

## Narayam (Paperclip AI Fork), Qwen Code & Isolated GUI Bot Display (`home/agents.nix`)

`home/agents.nix` installs **Node.js 24**, `pnpm`, `python3`, `uv`, **`qwen-code`**, and an isolated headless X11 stack (`Xvfb` + `openbox` + `xdotool` + `wmctrl` + `maim` + localhost-only `x11vnc`) so GUI-controlling bots can run in the background without hijacking your real mouse or keyboard. (`home/shell.nix` also puts `~/.blood/bin` on `PATH` after `make blood-install`.)

### Starting Narayam ([Ezhuthachan-Industries/narayam](https://github.com/Ezhuthachan-Industries/narayam))
`flake.nix` pins `github:joreb/narayam-config` (linking its `config/opencode.json` to `~/.config/opencode/opencode.json` with your Ollama Cloud models and `narayam-memory` MCP server) and defaults `my.agents.narayam` to your lazy-loaded **`Ezhuthachan-Industries/narayam`** (`custom-slim`) build at `~/Github/narayam` with workspace `~/Github/narayam-config`:
```bash
narayam-up                      # Clones/builds Narayam & workspace (if missing), onboards, and starts server
narayam doctor                  # Run diagnostics from any directory
narayam runtime setup antigravity
```
Once initialized, you can set `my.agents.narayam.enableService = true;` in `home/default.nix` to auto-start Narayam via a systemd user service (`narayam.service`) on login.

### Running GUI / PC-Control Bots on an Isolated Display (`:99`)
```bash
agent-display start                    # Starts Xvfb :99 + Openbox + local VNC (127.0.0.1:5900)
agent-display run <your-bot-command>   # Launches a bot inside DISPLAY=:99
agent-display view                     # Watch or intervene live via VNC
agent-display status                   # Check PIDs and display info
agent-display stop                     # Stop Xvfb, Openbox, and x11vnc
```
Set `my.agents.installChromium = true;` in `home/default.nix` if you also want Nix to manage Chromium for Playwright browser agents.

## Declarative Desktop Apps via Flatpak (`home/apps.nix`)

GPU-accelerated desktop apps are managed declaratively via **`nix-flatpak`** inside the same Home Manager flake—so they run cleanly on CachyOS, Arch, Fedora, or Ubuntu without `nixGL` or Mesa driver mismatches.

1. Ensure `flatpak` is installed on the host distro (`sudo pacman -S flatpak` on CachyOS/Arch).
2. Export any Flatpaks you already have installed:
   ```bash
   make flatpak-dump
   ```
3. Uncomment or add Flathub app IDs in `home/apps.nix` (or `my.desktopApps.extraFlatpaks` in `home/default.nix`), then run `make switch`.
4. Update Flatpak apps anytime with `make flatpak-update`.

