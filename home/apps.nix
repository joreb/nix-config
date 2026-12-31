{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.desktopApps;
in
{
  options.my.desktopApps = {
    enable = lib.mkEnableOption "declarative GUI desktop apps via nix-flatpak (Flathub)";

    updateOnActivation = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Update Flatpak apps automatically during `home-manager switch`.
        Disabled by default so switches stay fast and work offline; run `make flatpak-update` instead.
      '';
    };

    uninstallUnmanaged = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Automatically remove user Flatpak apps not declared in `packages`.
        Set true once you have exported all apps you want via `make flatpak-dump`.
      '';
    };

    extraFlatpaks = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Additional Flathub app IDs to install declaratively.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Ensure the `flatpak` CLI is available in PATH (host distro flatpak is still
    # recommended for desktop portals and system-wide integration).
    home.packages = [ pkgs.flatpak ];

    services.flatpak = {
      enable = true;

      remotes = [
        {
          name = "flathub";
          location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
        }
      ];

      update.onActivation = cfg.updateOnActivation;
      uninstallUnmanaged = cfg.uninstallUnmanaged;

      # Declarative GUI desktop apps (GPU-accelerated apps run cleanly on any Linux
      # distro using Flatpak's host-compatible Mesa/Vulkan runtimes—no nixGL required).
      #
      # Run `make flatpak-dump` to print app IDs currently installed on your machine,
      # then uncomment or add the ones you want below.
      packages = [
        # --- Utilities ---
        "com.github.tchx84.Flatseal" # GUI permission manager for Flatpak apps

        # --- AI & Local Models ---
        # Note: Neither Ollama nor Google Antigravity (`agy`) has an official Flathub package.
        # Ollama CLI/server is managed in home/agents.nix; `agy` CLI is installed by scripts/bootstrap.sh.
        "com.jeffser.Alpaca" # Official Flathub GUI frontend for Ollama

        # --- Development & Git ---
        "com.visualstudio.code" # Visual Studio Code
        "io.github.shiftey.Desktop" # GitHub Desktop

        # --- 3D, Photonics & EDA ---
        "org.blender.Blender" # Blender
        "de.klayout.KLayout" # KLayout GDSII layout viewer & DRC tool

        # --- Browsers ---
        "com.brave.Browser" # Brave Browser
        # "org.mozilla.firefox"
        # "app.zen_browser.zen"

        # --- Extra Editors & Notes ---
        # "dev.zed.Zed"
        # "md.obsidian.Obsidian"

        # --- Communication & Media ---
        # "dev.vencord.Vesktop"
        # "org.videolan.VLC"
        # "com.obsproject.Studio"

        # --- Productivity & Security ---
        # "org.libreoffice.LibreOffice"
        # "org.keepassxc.KeePassXC"
        # "com.bitwarden.desktop"
      ] ++ cfg.extraFlatpaks;

      # Global overrides for Breeze Dark theming on Openbox (X11) / Wayland
      overrides.settings = {
        global = {
          Context.sockets = [
            "wayland"
            "fallback-x11"
          ];
          Environment = {
            GTK_THEME = "Breeze-Dark";
            XCURSOR_THEME = "breeze_cursors";
            XCURSOR_SIZE = "24";
          };
        };

        # Allow Flatpak VS Code to access host projects and spawn host shell/toolchains
        # (rustup, uv, gh, nix) via `flatpak-spawn --host`
        "com.visualstudio.code" = {
          Context.filesystems = [ "host" ];
          "Session Bus Policy" = {
            "org.freedesktop.Flatpak" = "talk";
          };
        };
      };
    };

    # Ensure user and system Flatpak .desktop icons are discovered by launchers (rofi, etc.)
    xdg.systemDirs.data = [
      "${config.xdg.dataHome}/flatpak/exports/share"
      "/var/lib/flatpak/exports/share"
    ];
  };
}
