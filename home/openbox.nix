{
  config,
  lib,
  pkgs,
  openbox-themes,
  openbox-themes-terroo,
  ...
}:
let
  cfg = config.my.openboxKde;

  # Automatically expose every valid Openbox theme directory (<name>/openbox-3/themerc)
  mkThemeFiles =
    src:
    let
      themes = lib.filterAttrs (
        name: type: type == "directory" && builtins.pathExists "${src}/${name}/openbox-3/themerc"
      ) (builtins.readDir src);
    in
    lib.mapAttrs' (
      name: _:
      lib.nameValuePair "themes/${name}" {
        source = "${src}/${name}";
        recursive = true;
      }
    ) themes;

  addyThemeFiles = mkThemeFiles openbox-themes;
  terrooThemeFiles = mkThemeFiles openbox-themes-terroo;

  screenshotScript = pkgs.writeShellScriptBin "ob-screenshot" ''
    set -euo pipefail
    DIR="$HOME/Pictures/Screenshots"
    mkdir -p "$DIR"
    FILE="$DIR/screenshot-$(date +%Y%m%d-%H%M%S).png"

    case "''${1:-full}" in
      area)
        ${pkgs.maim}/bin/maim -s "$FILE"
        ;;
      *)
        ${pkgs.maim}/bin/maim "$FILE"
        ;;
    esac

    ${pkgs.xclip}/bin/xclip -selection clipboard -t image/png < "$FILE"
    if command -v notify-send >/dev/null 2>&1; then
      notify-send "Screenshot saved" "$FILE (copied to clipboard)"
    fi
  '';

  sessionScript = pkgs.writeShellScriptBin "openbox-nix-session" ''
    # Load Nix and Home Manager environment variables when launched from
    # LightDM, SDDM, Ly, or startx on non-NixOS Linux.
    if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
      . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
    fi
    if [ -e "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh" ]; then
      . "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh"
    fi
    if [ -e "$HOME/.local/state/nix/profiles/home-manager/home-path/etc/profile.d/hm-session-vars.sh" ]; then
      . "$HOME/.local/state/nix/profiles/home-manager/home-path/etc/profile.d/hm-session-vars.sh"
    fi

    export XDG_CURRENT_DESKTOP="Openbox"
    export QT_QPA_PLATFORMTHEME="qt6ct"
    exec ${pkgs.openbox}/bin/openbox-session
  '';

  qtctConf = ''
    [Appearance]
    color_scheme_path=${config.xdg.configHome}/qt6ct/colors/breeze-dark.conf
    custom_palette=true
    icon_theme=breeze-dark
    standard_dialogs=default
    style=Breeze

    [Fonts]
    fixed="JetBrains Mono,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    general="Noto Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  '';

  breezeDarkQtColors = ''
    [ColorScheme]
    active_colors=#ffeff0f1, #ff31363b, #ff474d54, #ff3c4147, #ff191b1d, #ff272b2f, #ffeff0f1, #ffffffff, #ffeff0f1, #ff1b1e20, #ff232629, #ff141618, #ff3daee9, #ffeff0f1, #ff2980b9, #ff9b59b6, #ff232629, #ff000000, #ff31363b, #ffeff0f1, #80eff0f1
    disabled_colors=#ff6e757c, #ff2a2e32, #ff3b4046, #ff31363b, #ff16181a, #ff232629, #ff6e757c, #ffffffff, #ff6e757c, #ff181a1c, #ff1f2225, #ff121416, #ff2a2e32, #ff6e757c, #ff225f87, #ff6d3f80, #ff1f2225, #ff000000, #ff2a2e32, #ff6e757c, #806e757c
    inactive_colors=#ffeff0f1, #ff31363b, #ff474d54, #ff3c4147, #ff191b1d, #ff272b2f, #ffeff0f1, #ffffffff, #ffeff0f1, #ff1b1e20, #ff232629, #ff141618, #ff1f485e, #ffeff0f1, #ff2980b9, #ff9b59b6, #ff232629, #ff000000, #ff31363b, #ffeff0f1, #80eff0f1
  '';

  rcXmlFile = pkgs.writeText "openbox-rc.xml" (
    builtins.replaceStrings
      [ "<name>Breeze-Dark</name>" ]
      [ "<name>${cfg.theme}</name>" ]
      (builtins.readFile ../dotfiles/openbox/rc.xml)
  );
in
{
  options.my.openboxKde = {
    enable = lib.mkEnableOption "ultra-low-RAM KDE Breeze Dark desktop built on Openbox";

    theme = lib.mkOption {
      type = lib.types.str;
      default = "Breeze-Dark";
      description = ''
        Active Openbox window theme name. Use "Breeze-Dark", any theme from
        joreb/openbox-themes (e.g. "Dracula", "Dracula-withoutBorder",
        "Nord-Openbox-theme", "Arc-Darkest", "Box-Dark", "Prismatic-Night",
        "Surreal_Gentoo", "Yaru"), or any theme from
        addy-dclxvi/openbox-theme-collections (e.g. "Arc-Clone", "Raven-Crimson",
        "Triste-Froly", "Pelangi", "Blocks", "Numix-Clone", "Vent").
      '';
    };

    enableCompositor = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Run picom with the lightweight xrender backend (~12 MB RAM) for subtle Plasma-like shadows.
        Set false for absolute minimum RAM (~40 MB total idle desktop).
      '';
    };

    enableNotifications = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Run dunst (~6 MB RAM) for KDE Breeze Dark desktop notifications.";
    };

    enableSuperTap = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Run ksuperkey (~2 MB RAM) so tapping Super opens the Kickoff-style app menu.";
    };

    enableAudioTray = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Run volumeicon (~6 MB RAM) in the system tray. Disabled by default to keep
        idle RAM at 0 MB (use volume media keys / Super+M and pavucontrol on demand).
      '';
    };

    enableKeePassXC = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Start KeePassXC minimized in the system tray on login so it can act as your
        OS Secret Service keyring (org.freedesktop.secrets) for all apps.
      '';
    };

    monitorCommand = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        Optional synchronous xrandr command run before tint2 and wallpaper when multiple
        screens are connected so multi-monitor layouts never race on login. When only one
        screen is connected, the inbuilt display (or singleMonitorCommand) is used instead.
        Set null on single-monitor or portable hosts.
      '';
    };

    singleMonitorCommand = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        Optional synchronous xrandr command run when only a single screen is connected.
        If null, automatically enables the inbuilt display (eDP*/LVDS*, or the single
        connected output) as primary and turns off disconnected outputs.
      '';
    };

    wallpaper = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        Optional absolute path to a wallpaper image. If null, uses ~/.fehbg when executable
        or falls back to a zero-RAM Breeze Dark solid background (#1e2227).
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    fonts.fontconfig.enable = true;

    home.packages =
      with pkgs;
      [
        # Core Openbox + ultra-light desktop shell (~40-60 MB total idle RAM)
        openbox
        tint2
        rofi
        xsettingsd
        polkit_gnome
        feh
        hsetroot
        xdotool
        wmctrl
        i3lock
        maim
        slop
        xclip
        arandr
        lxappearance

        # Lightweight on-demand apps (0 MB idle when closed)
        thunar
        sakura
        xfce4-taskmanager
        lxqt.pavucontrol-qt
        lxqt.obconf-qt
        micro

        # KDE Breeze visual stack (Qt6 + GTK + Icons + Cursors) & clean fonts
        kdePackages.breeze
        kdePackages.breeze-gtk
        kdePackages.breeze-icons
        qt6Packages.qt6ct
        noto-fonts
        jetbrains-mono

        # Helper wrappers
        screenshotScript
        sessionScript
      ]
      ++ lib.optional cfg.enableCompositor picom
      ++ lib.optional cfg.enableNotifications dunst
      ++ lib.optional cfg.enableNotifications libnotify
      ++ lib.optional cfg.enableSuperTap ksuperkey
      ++ lib.optional cfg.enableAudioTray volumeicon;

    # Unified KDE Breeze Dark theming across GTK, Qt, and X11 cursors (0 MB idle)
    gtk = {
      enable = true;
      theme = {
        name = "Breeze-Dark";
        package = pkgs.kdePackages.breeze-gtk;
      };
      iconTheme = {
        name = "breeze-dark";
        package = pkgs.kdePackages.breeze-icons;
      };
      cursorTheme = {
        name = "breeze_cursors";
        package = pkgs.kdePackages.breeze;
        size = 24;
      };
      font = {
        name = "Noto Sans";
        size = 10;
      };
      gtk3.extraConfig = {
        gtk-application-prefer-dark-theme = 1;
      };
      gtk4 = {
        theme = config.gtk.theme;
        extraConfig = {
          gtk-application-prefer-dark-theme = 1;
        };
      };
    };

    qt = {
      enable = true;
      platformTheme.name = "qtct";
      style = {
        name = "breeze";
        package = pkgs.kdePackages.breeze;
      };
    };

    home.pointerCursor = {
      enable = true;
      name = "breeze_cursors";
      package = pkgs.kdePackages.breeze;
      size = 24;
      gtk.enable = true;
      x11.enable = true;
    };

    xdg.configFile = {
      # Lightweight GTK XSETTINGS daemon (< 1 MB RAM)
      "xsettingsd/xsettingsd.conf".text = ''
        Net/ThemeName "Breeze-Dark"
        Net/IconThemeName "breeze-dark"
        Gtk/FontName "Noto Sans 10"
        Gtk/CursorThemeName "breeze_cursors"
      '';

      # Pre-configure qt6ct/qt5ct with the Breeze Dark palette so Qt apps match immediately
      "qt6ct/qt6ct.conf".text = qtctConf;
      "qt6ct/colors/breeze-dark.conf".text = breezeDarkQtColors;
      "qt5ct/qt5ct.conf".text = qtctConf;
      "qt5ct/colors/breeze-dark.conf".text = breezeDarkQtColors;

      # Openbox configuration (rc.xml is installed writable via home.activation.openboxRcXml so obconf-qt can save)
      "openbox/menu.xml".source = ../dotfiles/openbox/menu.xml;
      "openbox/autostart" = {
        executable = true;
        text = ''
          #!/usr/bin/env sh
          # Ultra-low-RAM KDE Breeze Dark Openbox startup (~40-60 MB idle)

          export XDG_CURRENT_DESKTOP="Openbox"
          export QT_QPA_PLATFORMTHEME="qt6ct"

          # 1. Monitor layout runs synchronously FIRST so tint2 and wallpaper never race.
          #    If multiple screens are connected, apply the multiscreen layout;
          #    otherwise, enable the inbuilt screen.
          ${
            if cfg.monitorCommand != null then
              ''
                if command -v xrandr >/dev/null 2>&1; then
                  XRANDR_QUERY="$(xrandr --query)"
                  CONNECTED_OUTPUTS="$(printf '%s\n' "$XRANDR_QUERY" | awk '/ connected/{print $1}')"
                  DISCONNECTED_OUTPUTS="$(printf '%s\n' "$XRANDR_QUERY" | awk '/ disconnected/{print $1}')"
                  SCREEN_COUNT="$(printf '%s\n' "$CONNECTED_OUTPUTS" | awk 'NF{c++} END{print c+0}')"

                  if [ "$SCREEN_COUNT" -gt 1 ]; then
                    if ! ${cfg.monitorCommand}; then
                      FALLBACK_ARGS=""
                      for OUT in $CONNECTED_OUTPUTS; do
                        FALLBACK_ARGS="$FALLBACK_ARGS --output $OUT --auto"
                      done
                      for OUT in $DISCONNECTED_OUTPUTS; do
                        FALLBACK_ARGS="$FALLBACK_ARGS --output $OUT --off"
                      done
                      [ -n "$FALLBACK_ARGS" ] && xrandr $FALLBACK_ARGS || true
                    fi
                  else
                    ${
                      if cfg.singleMonitorCommand != null then
                        ''
                          ${cfg.singleMonitorCommand} || true
                        ''
                      else
                        ''
                          INBUILT="$(printf '%s\n' "$CONNECTED_OUTPUTS" | grep -E '^(eDP|LVDS)' | head -n 1 || true)"
                          [ -n "$INBUILT" ] || INBUILT="$(printf '%s\n' "$CONNECTED_OUTPUTS" | head -n 1 || true)"
                          OFF_ARGS=""
                          for OUT in $DISCONNECTED_OUTPUTS; do
                            OFF_ARGS="$OFF_ARGS --output $OUT --off"
                          done
                          if [ -n "$INBUILT" ]; then
                            xrandr --output "$INBUILT" --primary --auto $OFF_ARGS || true
                          fi
                        ''
                    }
                  fi
                fi
              ''
            else
              ''
                if command -v autorandr >/dev/null 2>&1; then
                  autorandr --change || true
                fi
              ''
          }

          # 2. Wallpaper (falls back cleanly to solid Breeze Dark #1e2227 with no errors)
          ${
            if cfg.wallpaper != null then
              ''
                if [ -f "${cfg.wallpaper}" ]; then
                  feh --no-fehbg --bg-fill "${cfg.wallpaper}" &
                else
                  hsetroot -solid "#1e2227" &
                fi
              ''
            else
              ''
                if [ -x "$HOME/.fehbg" ]; then
                  "$HOME/.fehbg" &
                else
                  hsetroot -solid "#1e2227" &
                fi
              ''
          }

          # 3. Lightweight GTK theme daemon (< 1 MB)
          pgrep -x xsettingsd >/dev/null 2>&1 || xsettingsd &

          # 4. Optional ultra-light compositor (xrender backend, ~12 MB; guarded against duplicates)
          ${lib.optionalString cfg.enableCompositor ''
            if ! pgrep -x picom >/dev/null 2>&1; then
              picom --config "${config.xdg.configHome}/picom/picom.conf" -b
            fi
          ''}

          # 5. KDE Breeze-styled bottom taskbar (~12 MB)
          pgrep -x tint2 >/dev/null 2>&1 || tint2 -c "${config.xdg.configHome}/tint2/tint2rc" &

          # 6. Optional Breeze Dark notifications (~6 MB)
          ${lib.optionalString cfg.enableNotifications ''
            pgrep -x dunst >/dev/null 2>&1 || dunst &
          ''}

          # 7. Optional Super-key single-tap for Kickoff app menu (~2 MB)
          ${lib.optionalString cfg.enableSuperTap ''
            if ! pgrep -x ksuperkey >/dev/null 2>&1 && command -v ksuperkey >/dev/null 2>&1; then
              ksuperkey -e 'Super_L=Alt_L|F1' &
            fi
          ''}

          # 8. Lightweight Polkit agent (~12 MB; lighter than Qt6/LXQt polkit)
          if ! pgrep -f polkit-gnome-authentication-agent-1 >/dev/null 2>&1; then
            ${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1 &
          fi

          # 9. Optional audio tray icon (disabled by default; use wpctl keys + pavucontrol for 0 MB idle)
          ${lib.optionalString cfg.enableAudioTray ''
            pgrep -x volumeicon >/dev/null 2>&1 || volumeicon &
          ''}

          # 10. KeePassXC minimized in tray (password vault + OS Secret Service keyring)
          ${lib.optionalString cfg.enableKeePassXC ''
            if ! pgrep -x keepassxc >/dev/null 2>&1 && command -v keepassxc >/dev/null 2>&1; then
              keepassxc --minimized &
            fi
          ''}
        '';
      };

      # Panel, launchers, notifications, compositor, terminal, and Thunar custom actions
      "tint2/tint2rc".source = ../dotfiles/tint2/tint2rc;
      "rofi/krunner.rasi".source = ../dotfiles/rofi/krunner.rasi;
      "rofi/kickoff.rasi".source = ../dotfiles/rofi/kickoff.rasi;
      "dunst/dunstrc".source = ../dotfiles/dunst/dunstrc;
      "picom/picom.conf".source = ../dotfiles/picom/picom.conf;
      "sakura/sakura.conf".source = ../dotfiles/sakura/sakura.conf;
      "Thunar/uca.xml".source = ../dotfiles/thunar/uca.xml;
    };

    # Install a writable ~/.config/openbox/rc.xml copy (not a read-only /nix/store symlink)
    # so obconf-qt can save theme/config changes without permission errors.
    # Re-syncs automatically whenever dotfiles/openbox/rc.xml or my.openboxKde.theme changes.
    home.activation.openboxRcXml = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      OB_DIR="${config.xdg.configHome}/openbox"
      RC_FILE="$OB_DIR/rc.xml"
      STAMP_FILE="$OB_DIR/.rc.xml.nix-source"
      NEW_SRC="${rcXmlFile}"
      LAST_SRC=""
      if [ -f "$STAMP_FILE" ]; then
        LAST_SRC="$(cat "$STAMP_FILE")"
      fi

      run mkdir -p "$OB_DIR"
      if [ -L "$RC_FILE" ] || [ ! -f "$RC_FILE" ] || [ "$LAST_SRC" != "$NEW_SRC" ]; then
        run rm -f "$RC_FILE"
        run install -m 0644 "$NEW_SRC" "$RC_FILE"
        if [ -z "''${DRY_RUN:-}" ]; then
          printf '%s\n' "$NEW_SRC" > "$STAMP_FILE"
        fi
      fi
    '';

    # Themes from addy-dclxvi/openbox-theme-collections, joreb/openbox-themes (fork), + custom Breeze-Dark
    xdg.dataFile =
      addyThemeFiles
      // terrooThemeFiles
      // {
        "themes/Breeze-Dark/openbox-3/themerc".source = ../dotfiles/openbox/theme/themerc;
        "themes/Breeze-Dark/openbox-3/close.xbm".source = ../dotfiles/openbox/theme/close.xbm;
        "themes/Breeze-Dark/openbox-3/max.xbm".source = ../dotfiles/openbox/theme/max.xbm;
        "themes/Breeze-Dark/openbox-3/max_toggled.xbm".source = ../dotfiles/openbox/theme/max_toggled.xbm;
        "themes/Breeze-Dark/openbox-3/iconify.xbm".source = ../dotfiles/openbox/theme/iconify.xbm;
      };
  };
}
