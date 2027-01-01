{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.desktopApps;

  # Official Internxt CLI wrapper via Nix-managed Node 24 (no official Flathub/nixpkgs package)
  internxtCli = pkgs.writeShellScriptBin "internxt" ''
    exec ${pkgs.nodejs_24}/bin/npx --yes @internxt/cli "$@"
  '';

  # Native messaging bridge files copied as real files (not /nix/store symlinks)
  # so Flatpak Brave can invoke host `keepassxc-proxy` via `flatpak-spawn --host`.
  braveKeePassWrapperPath = "${config.home.homeDirectory}/.var/app/com.brave.Browser/data/bin/keepassxc-proxy-wrapper.sh";
  braveKeePassWrapper = pkgs.writeText "keepassxc-proxy-wrapper.sh" ''
    #!/bin/sh
    exec flatpak-spawn --host ${pkgs.keepassxc}/bin/keepassxc-proxy "$@"
  '';
  braveKeePassManifest = pkgs.writeText "org.keepassxc.keepassxc_browser.json" (
    builtins.toJSON {
      allowed_origins = [
        "chrome-extension://pdffhmdngciaglkoonimfcmckehcpafo/"
        "chrome-extension://oboonakemofpalcgghocfoadofidjkkk/"
      ];
      description = "KeePassXC integration with native messaging support";
      name = "org.keepassxc.keepassxc_browser";
      path = braveKeePassWrapperPath;
      type = "stdio";
    }
  );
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
    # Ensure `flatpak`, `internxt` CLI, and `rclone` (for WebDAV mounting) are in PATH.
    home.packages = [
      pkgs.flatpak
      pkgs.rclone
      internxtCli
    ];

    services.flatpak = {
      enable = true;

      remotes = [
        {
          name = "flathub";
          location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
        }
        {
          name = "flatpark";
          location = "https://dl.flatpark.org/flatpark.flatpakrepo";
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
        "dev.deedles.Trayscale" # Tailscale GUI frontend (connects to host tailscaled)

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

        # --- Notes & Knowledge ---
        "md.obsidian.Obsidian" # Obsidian

        # --- Extra Editors ---
        # "dev.zed.Zed"

        # --- Communication, Email & Media ---
        "org.mozilla.thunderbird" # Thunderbird email & calendar client
        {
          appId = "rocks.zapfast.ZapFast";
          origin = "flatpark";
        }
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

        # Allow Flatpak Brave to bridge out to host `keepassxc-proxy` via `flatpak-spawn --host`
        "com.brave.Browser" = {
          "Session Bus Policy" = {
            "org.freedesktop.Flatpak" = "talk";
          };
        };
      };
    };

    # Bridge Flatpak Brave -> native Nix KeePassXC (`keepassxc-proxy`).
    # Installs real files (not /nix/store symlinks) because /nix/store is not mounted inside Flatpak.
    home.activation.setupBraveKeePassXC = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      BRAVE_DIR="${config.home.homeDirectory}/.var/app/com.brave.Browser"
      run mkdir -p \
        "$BRAVE_DIR/data/bin" \
        "$BRAVE_DIR/config/BraveSoftware/Brave-Browser/NativeMessagingHosts"
      run install -m 0755 ${braveKeePassWrapper} "${braveKeePassWrapperPath}"
      run install -m 0644 ${braveKeePassManifest} \
        "$BRAVE_DIR/config/BraveSoftware/Brave-Browser/NativeMessagingHosts/org.keepassxc.keepassxc_browser.json"
    '';

    # Ensure user and system Flatpak .desktop icons are discovered by launchers (rofi, etc.)
    xdg.systemDirs.data = [
      "${config.xdg.dataHome}/flatpak/exports/share"
      "/var/lib/flatpak/exports/share"
    ];
  };
}
