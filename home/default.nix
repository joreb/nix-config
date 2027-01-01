{
  user,
  ...
}:
{
  imports = [
    ./packages.nix
    ./shell.nix
    ./git.nix
    ./dotfiles.nix
    ./homebrew.nix
    ./openbox.nix
    ./agents.nix
    ./apps.nix
    ./disks.nix
  ];

  home = {
    inherit (user) username homeDirectory stateVersion;
  };

  # Enables desktop entries, XDG data dirs, and environment integration on non-NixOS Linux distros.
  targets.genericLinux.enable = true;

  # Follow the XDG Base Directory Specification (~/.config, ~/.local/share, ~/.cache).
  xdg.enable = true;

  # Keep Nix flakes enabled per-user on any Linux machine you transfer to.
  xdg.configFile."nix/nix.conf".text = ''
    experimental-features = nix-command flakes
    warn-dirty = false
  '';

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;

  # Declarative Homebrew (Linuxbrew) integration.
  # Set autoSync = true if you want `home-manager switch` to automatically run `brew bundle`.
  my.homebrew = {
    enable = true;
    autoSync = false;
    cleanup = false;
    priority = "after-nix"; # Keep Nix binaries ahead of Homebrew in PATH
  };

  # Ultra-low-RAM KDE Breeze Dark Openbox desktop (~40-60 MB idle RAM).
  my.openboxKde = {
    enable = true;
    theme = "Breeze-Dark"; # Full-desktop preset: "Nord", "Dracula", "Catppuccin-Mocha", "Arc-Darkest", "Breeze-Dark", or any openbox-themes palette (live switch: `ob-theme <name>`)
    enableCompositor = true; # Set false to drop picom (~12 MB less RAM)
    enableNotifications = true; # dunst (~6 MB RAM)
    enableSuperTap = true; # ksuperkey (~2 MB RAM): tap Super for Kickoff menu
    enableAudioTray = false; # Keep 0 MB idle; use volume keys / Super+M + pavucontrol
    # Dual-monitor layout when multiple screens are connected (auto-falls back to inbuilt screen when undocked)
    monitorCommand = "xrandr --output eDP-1 --off --output DP-1 --primary --mode 2560x1440 --pos 1920x0 --rotate normal --output HDMI-1 --off --output HDMI-2 --mode 1920x1080 --pos 0x119 --rotate normal";
    wallpaper = null; # Uses ~/.fehbg if present, else solid #1e2227
  };

  # Narayam (Node 24) + isolated X11 virtual desktop (Xvfb + Openbox + local VNC)
  # so GUI-controlling bots can run in the background without stealing your real cursor.
  my.agents = {
    enable = true;
    narayam = {
      enable = true;
      workDir = "${user.homeDirectory}/Github/narayam-config";
      enableService = false; # Set true after running `narayam-up` once to auto-start on login
    };
    display = ":99";
    resolution = "1920x1080x24";
    enableVnc = true; # Localhost-only (127.0.0.1:5900); watch with `agent-display view`
    vncPort = 5900;
    installChromium = false; # Set true to manage Chromium via Nix for Playwright bots
    enableOllama = false; # Managed by official prebuilt GPU installer (`make ollama-install` / bootstrap.sh)
    ollamaAcceleration = "cpu"; # Only used if enableOllama = true
  };

  # Declarative GUI desktop apps managed via nix-flatpak (Flathub).
  # Add app IDs in home/apps.nix or via extraFlatpaks below.
  my.desktopApps = {
    enable = true;
    updateOnActivation = false;
    uninstallUnmanaged = false; # Set true once all desired Flatpaks are declared
    extraFlatpaks = [ ];
  };
}
