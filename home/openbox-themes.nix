{
  lib,
  pkgs,
  config,
}:
let
  catppuccinMochaGtk = pkgs.catppuccin-gtk.override {
    variant = "mocha";
    accents = [ "mauve" ];
  };

  # Hex (#rrggbb) -> #ffrrggbb / #80rrggbb helpers for Qt color palettes
  stripHash = hex: lib.removePrefix "#" hex;
  qtColor = hex: "#ff${stripHash hex}";
  qtAlpha80 = hex: "#80${stripHash hex}";

  # Unified full-desktop theme presets:
  # Nord, Dracula, Catppuccin-Mocha, Arc-Darkest, Breeze-Dark,
  # plus every palette found in joreb/openbox-themes.
  presets = {
    Breeze-Dark = {
      openbox = "Breeze-Dark";
      gtk = "Breeze-Dark";
      icons = "breeze-dark";
      dark = true;
      bg = "#232629";
      bgAlt = "#2a2e32";
      bgDark = "#1b1e20";
      border = "#31363b";
      fg = "#eff0f1";
      fgMuted = "#9da4ab";
      accent = "#3daee9";
      accentFg = "#ffffff";
      urgent = "#da4453";
      wallpaperSolid = "#1e2227";
      sakuraFore = "rgb(239,240,241)";
      sakuraBack = "rgb(27,30,32)";
      sakuraCurs = "rgb(61,174,233)";
    };

    Nord = {
      openbox = "Nord-Openbox-theme";
      gtk = "Nordic";
      icons = "Papirus-Dark";
      dark = true;
      bg = "#2e3440";
      bgAlt = "#3b4252";
      bgDark = "#242933";
      border = "#4c566a";
      fg = "#eceff4";
      fgMuted = "#d8dee9";
      accent = "#88c0d0";
      accentFg = "#2e3440";
      urgent = "#bf616a";
      wallpaperSolid = "#242933";
      sakuraFore = "rgb(236,239,244)";
      sakuraBack = "rgb(46,52,64)";
      sakuraCurs = "rgb(136,192,208)";
    };

    Dracula = {
      openbox = "Dracula";
      gtk = "Dracula";
      icons = "Dracula";
      dark = true;
      bg = "#282a36";
      bgAlt = "#44475a";
      bgDark = "#21222c";
      border = "#6272a4";
      fg = "#f8f8f2";
      fgMuted = "#b4b9d6";
      accent = "#bd93f9";
      accentFg = "#282a36";
      urgent = "#ff5555";
      wallpaperSolid = "#1e1f29";
      sakuraFore = "rgb(248,248,242)";
      sakuraBack = "rgb(40,42,54)";
      sakuraCurs = "rgb(189,147,249)";
    };

    Dracula-withoutBorder = {
      openbox = "Dracula-withoutBorder";
      gtk = "Dracula";
      icons = "Dracula";
      dark = true;
      bg = "#282a36";
      bgAlt = "#44475a";
      bgDark = "#21222c";
      border = "#6272a4";
      fg = "#f8f8f2";
      fgMuted = "#b4b9d6";
      accent = "#bd93f9";
      accentFg = "#282a36";
      urgent = "#ff5555";
      wallpaperSolid = "#1e1f29";
      sakuraFore = "rgb(248,248,242)";
      sakuraBack = "rgb(40,42,54)";
      sakuraCurs = "rgb(189,147,249)";
    };

    Catppuccin-Mocha = {
      openbox = "Catppuccin-Mocha";
      gtk = "catppuccin-mocha-mauve-standard";
      icons = "Papirus-Dark";
      dark = true;
      bg = "#1e1e2e";
      bgAlt = "#313244";
      bgDark = "#181825";
      border = "#45475a";
      fg = "#cdd6f4";
      fgMuted = "#a6adc8";
      accent = "#cba6f7";
      accentFg = "#1e1e2e";
      urgent = "#f38ba8";
      wallpaperSolid = "#181825";
      sakuraFore = "rgb(205,214,244)";
      sakuraBack = "rgb(30,30,46)";
      sakuraCurs = "rgb(203,166,247)";
    };

    Arc-Darkest = {
      openbox = "Arc-Darkest";
      gtk = "Arc-Dark";
      icons = "Papirus-Dark";
      dark = true;
      bg = "#1c1f26";
      bgAlt = "#242730";
      bgDark = "#14171c";
      border = "#2d3036";
      fg = "#d3dae3";
      fgMuted = "#8f98a6";
      accent = "#4b8cd8";
      accentFg = "#ffffff";
      urgent = "#e06c75";
      wallpaperSolid = "#16191f";
      sakuraFore = "rgb(211,218,227)";
      sakuraBack = "rgb(28,31,38)";
      sakuraCurs = "rgb(75,140,216)";
    };

    Joy = {
      openbox = "Joy";
      gtk = "Nordic";
      icons = "Papirus-Dark";
      dark = true;
      bg = "#3b4252";
      bgAlt = "#434c5e";
      bgDark = "#2e3440";
      border = "#5c6780";
      fg = "#f9f9f9";
      fgMuted = "#c8d0e0";
      accent = "#89ccf7";
      accentFg = "#2e3440";
      urgent = "#fa74b2";
      wallpaperSolid = "#2e3440";
      sakuraFore = "rgb(249,249,249)";
      sakuraBack = "rgb(59,66,82)";
      sakuraCurs = "rgb(137,204,247)";
    };

    Box-Dark = {
      openbox = "Box-Dark";
      gtk = "Nordic-darker";
      icons = "Papirus-Dark";
      dark = true;
      bg = "#3b4252";
      bgAlt = "#434c5e";
      bgDark = "#2e3440";
      border = "#4c566a";
      fg = "#f9f9f9";
      fgMuted = "#c5cdd9";
      accent = "#89ccf7";
      accentFg = "#2e3440";
      urgent = "#bf616a";
      wallpaperSolid = "#2e3440";
      sakuraFore = "rgb(249,249,249)";
      sakuraBack = "rgb(46,52,64)";
      sakuraCurs = "rgb(137,204,247)";
    };

    Afterpiece = {
      openbox = "Afterpiece";
      gtk = "Arc-Dark";
      icons = "Papirus-Dark";
      dark = true;
      bg = "#2d2d2d";
      bgAlt = "#383838";
      bgDark = "#212121";
      border = "#484848";
      fg = "#dcdcdc";
      fgMuted = "#9e9e9e";
      accent = "#6363cc";
      accentFg = "#fdfdfd";
      urgent = "#e06c75";
      wallpaperSolid = "#222222";
      sakuraFore = "rgb(220,220,220)";
      sakuraBack = "rgb(33,33,33)";
      sakuraCurs = "rgb(99,99,204)";
    };

    Pelangi = {
      openbox = "Pelangi";
      gtk = "Arc-Dark";
      icons = "Papirus-Dark";
      dark = true;
      bg = "#2f343f";
      bgAlt = "#3b414e";
      bgDark = "#252932";
      border = "#4f5666";
      fg = "#f8f8f2";
      fgMuted = "#b3b3ae";
      accent = "#89d0ba";
      accentFg = "#2f343f";
      urgent = "#cc619f";
      wallpaperSolid = "#252932";
      sakuraFore = "rgb(248,248,242)";
      sakuraBack = "rgb(47,52,63)";
      sakuraCurs = "rgb(137,208,186)";
    };

    Prismatic-Night = {
      openbox = "Prismatic-Night";
      gtk = "Arc-Dark";
      icons = "Papirus-Dark";
      dark = true;
      bg = "#222d32";
      bgAlt = "#29353b";
      bgDark = "#1c1e21";
      border = "#37474f";
      fg = "#e0e6ed";
      fgMuted = "#9ba8bb";
      accent = "#9edf1d";
      accentFg = "#1c1e21";
      urgent = "#ff441a";
      wallpaperSolid = "#1c1e21";
      sakuraFore = "rgb(224,230,237)";
      sakuraBack = "rgb(28,30,33)";
      sakuraCurs = "rgb(158,223,29)";
    };

    Raven-Crimson = {
      openbox = "Raven-Crimson";
      gtk = "Arc-Dark";
      icons = "Papirus-Dark";
      dark = true;
      bg = "#2f343f";
      bgAlt = "#3b414e";
      bgDark = "#242830";
      border = "#4b5263";
      fg = "#d3dae3";
      fgMuted = "#a8adb5";
      accent = "#dc143c";
      accentFg = "#ffffff";
      urgent = "#ff4d6d";
      wallpaperSolid = "#242830";
      sakuraFore = "rgb(211,218,227)";
      sakuraBack = "rgb(36,40,48)";
      sakuraCurs = "rgb(220,20,60)";
    };

    Surreal_Gentoo = {
      openbox = "Surreal_Gentoo";
      gtk = "Arc-Dark";
      icons = "Papirus-Dark";
      dark = true;
      bg = "#272c30";
      bgAlt = "#32383e";
      bgDark = "#1f2428";
      border = "#434a52";
      fg = "#bfc0d0";
      fgMuted = "#9394a2";
      accent = "#8889b8";
      accentFg = "#ffffff";
      urgent = "#e06c75";
      wallpaperSolid = "#1f2428";
      sakuraFore = "rgb(191,192,208)";
      sakuraBack = "rgb(31,36,40)";
      sakuraCurs = "rgb(136,137,184)";
    };

    Yaru = {
      openbox = "Yaru";
      gtk = "Yaru-dark";
      icons = "Yaru-dark";
      dark = true;
      bg = "#292927";
      bgAlt = "#383836";
      bgDark = "#1e1e1c";
      border = "#484845";
      fg = "#f5f5f5";
      fgMuted = "#aea79f";
      accent = "#e95420";
      accentFg = "#ffffff";
      urgent = "#c7162b";
      wallpaperSolid = "#2c001e";
      sakuraFore = "rgb(245,245,245)";
      sakuraBack = "rgb(41,41,39)";
      sakuraCurs = "rgb(233,84,32)";
    };

    Lovely = {
      openbox = "Lovely";
      gtk = "Arc";
      icons = "Papirus-Light";
      dark = false;
      bg = "#f9f9f9";
      bgAlt = "#eceff4";
      bgDark = "#e5e9f0";
      border = "#d8dee9";
      fg = "#373e4d";
      fgMuted = "#6d7688";
      accent = "#fa74b2";
      accentFg = "#ffffff";
      urgent = "#e05263";
      wallpaperSolid = "#e5e9f0";
      sakuraFore = "rgb(55,62,77)";
      sakuraBack = "rgb(249,249,249)";
      sakuraCurs = "rgb(250,116,178)";
    };

    Blocks = {
      openbox = "Blocks";
      gtk = "Arc";
      icons = "Papirus-Light";
      dark = false;
      bg = "#ffffff";
      bgAlt = "#f2f2f2";
      bgDark = "#e8e8e8";
      border = "#d6d6d6";
      fg = "#333333";
      fgMuted = "#777777";
      accent = "#e3788f";
      accentFg = "#ffffff";
      urgent = "#d94862";
      wallpaperSolid = "#e8e8e8";
      sakuraFore = "rgb(51,51,51)";
      sakuraBack = "rgb(255,255,255)";
      sakuraCurs = "rgb(227,120,143)";
    };

    Clair-Crimson = {
      openbox = "Clair-Crimson";
      gtk = "Arc";
      icons = "Papirus-Light";
      dark = false;
      bg = "#ffffff";
      bgAlt = "#f2f2f2";
      bgDark = "#e8e8e8";
      border = "#d6d6d6";
      fg = "#333333";
      fgMuted = "#777777";
      accent = "#dc143c";
      accentFg = "#ffffff";
      urgent = "#b01030";
      wallpaperSolid = "#e8e8e8";
      sakuraFore = "rgb(51,51,51)";
      sakuraBack = "rgb(255,255,255)";
      sakuraCurs = "rgb(220,20,60)";
    };
  };

  # Resolve a user theme name (or Openbox folder name like "Nord-Openbox-theme") to a preset
  resolvePresetName =
    name:
    if builtins.hasAttr name presets then
      name
    else if name == "Nord-Openbox-theme" then
      "Nord"
    else if name == "Catppuccin" then
      "Catppuccin-Mocha"
    else
      "Breeze-Dark";

  mkTint2rc = p: ''
    # Full-desktop themed tint2 bottom taskbar (all monitors)

    #-------------------------------------
    # Backgrounds
    # Background 1: Panel bar
    rounded = 0
    border_width = 1
    border_sides = T
    border_content_tint_weight = 0
    background_content_tint_weight = 0
    background_color = ${p.bg} 100
    border_color = ${p.border} 100
    background_color_hover = ${p.bg} 100
    border_color_hover = ${p.border} 100
    background_color_pressed = ${p.bg} 100
    border_color_pressed = ${p.border} 100

    # Background 2: Active task (top accent indicator)
    rounded = 0
    border_width = 2
    border_sides = T
    border_content_tint_weight = 0
    background_content_tint_weight = 0
    background_color = ${p.bgAlt} 100
    border_color = ${p.accent} 100
    background_color_hover = ${p.border} 100
    border_color_hover = ${p.accent} 100
    background_color_pressed = ${p.bgDark} 100
    border_color_pressed = ${p.accent} 100

    # Background 3: Inactive / hover task
    rounded = 0
    border_width = 2
    border_sides = T
    border_content_tint_weight = 0
    background_content_tint_weight = 0
    background_color = ${p.bg} 0
    border_color = ${p.bg} 0
    background_color_hover = ${p.bgAlt} 100
    border_color_hover = ${p.border} 100
    background_color_pressed = ${p.bgDark} 100
    border_color_pressed = ${p.accent} 100

    # Background 4: Urgent task
    rounded = 0
    border_width = 2
    border_sides = T
    border_content_tint_weight = 0
    background_content_tint_weight = 0
    background_color = ${p.urgent} 35
    border_color = ${p.urgent} 100
    background_color_hover = ${p.urgent} 50
    border_color_hover = ${p.urgent} 100
    background_color_pressed = ${p.urgent} 65
    border_color_pressed = ${p.urgent} 100

    # Background 5: Tooltip
    rounded = 2
    border_width = 1
    border_sides = TBLR
    border_content_tint_weight = 0
    background_content_tint_weight = 0
    background_color = ${p.bg} 100
    border_color = ${p.accent} 100

    #-------------------------------------
    # Panel layout: [Start Button] [Quick Launch] [Taskbar] [Systray] [Clock] [Show Desktop]
    panel_items = P:L:T:S:C:P
    panel_size = 100% 38
    panel_margin = 0 0
    panel_padding = 4 0 4
    panel_background_id = 1
    wm_menu = 1
    panel_dock = 0
    panel_pivot_struts = 0
    panel_position = bottom center horizontal
    panel_layer = top
    panel_monitor = all
    panel_shrink = 0
    autohide = 0
    strut_policy = follow_size
    panel_window_name = tint2
    disable_transparency = 1
    mouse_effects = 1
    font_shadow = 0

    #-------------------------------------
    # Button 1: Kickoff-style Application Launcher
    button = new
    button_text = Apps
    button_tooltip = Application Launcher (Alt+F1)
    button_font = Noto Sans Bold 10
    button_font_color = ${p.accent} 100
    button_padding = 10 0
    button_background_id = 3
    button_centered = 1
    button_lclick_command = rofi -show drun -theme ~/.config/rofi/kickoff.rasi
    button_rclick_command = rofi -show run -theme ~/.config/rofi/krunner.rasi

    #-------------------------------------
    # Quick Launchers
    launcher_padding = 4 0 6
    launcher_background_id = 0
    launcher_icon_background_id = 3
    launcher_icon_size = 22
    launcher_icon_asb = 100 0 0
    launcher_icon_theme_override = 1
    launcher_icon_theme = ${p.icons}
    startup_notifications = 0
    launcher_tooltip = 1
    launcher_item_app = thunar.desktop
    launcher_item_app = sakura.desktop

    #-------------------------------------
    # Taskbar
    taskbar_mode = single_desktop
    taskbar_hide_if_empty = 0
    taskbar_padding = 4 0 4
    taskbar_background_id = 0
    taskbar_active_background_id = 0
    taskbar_name = 0
    taskbar_distribute_size = 0
    taskbar_sort_order = none
    task_align = left

    task_text = 1
    task_icon = 1
    task_centered = 0
    urgent_nb_of_blink = 6
    task_maximum_size = 200 38
    task_padding = 8 4 6
    task_font = Noto Sans 9.5
    task_tooltip = 1
    task_thumbnail = 0
    task_font_color = ${p.fgMuted} 100
    task_active_font_color = ${p.fg} 100
    task_urgent_font_color = ${p.fg} 100
    task_iconified_font_color = ${p.fgMuted} 70
    task_background_id = 3
    task_active_background_id = 2
    task_urgent_background_id = 4
    task_iconified_background_id = 3
    mouse_left = toggle_iconify
    mouse_middle = close
    mouse_right = toggle
    mouse_scroll_up = toggle
    mouse_scroll_down = iconify

    #-------------------------------------
    # System Tray
    systray_padding = 6 4 8
    systray_background_id = 0
    systray_sort = ascending
    systray_icon_size = 20
    systray_icon_asb = 100 0 0
    systray_monitor = primary
    systray_name_filter =

    #-------------------------------------
    # Clock
    time1_format = %H:%M
    time2_format = %d.%m.%Y
    time1_font = Noto Sans Bold 9.5
    time2_font = Noto Sans 8
    time1_timezone =
    time2_timezone =
    clock_font_color = ${p.fg} 100
    clock_padding = 8 2
    clock_background_id = 3
    clock_tooltip = %A, %d %B %Y
    clock_lclick_command =
    clock_rclick_command =

    #-------------------------------------
    # Button 2: Show Desktop
    button = new
    button_text = ▭
    button_tooltip = Show Desktop (Super+D)
    button_font = Noto Sans 11
    button_font_color = ${p.fgMuted} 100
    button_padding = 6 0
    button_background_id = 3
    button_centered = 1
    button_lclick_command = wmctrl -k on || xdotool key super+d
    button_rclick_command = wmctrl -k off

    #-------------------------------------
    # Tooltip
    tooltip_show_timeout = 0.4
    tooltip_hide_timeout = 0.1
    tooltip_padding = 6 4
    tooltip_background_id = 5
    tooltip_font_color = ${p.fg} 100
    tooltip_font = Noto Sans 9
  '';

  mkKickoffRasi = p: ''
    /* Kickoff-style bottom-left application menu */

    * {
      bg:        ${p.bg};
      bg-alt:    ${p.bgAlt};
      bg-input:  ${p.bgDark};
      fg:        ${p.fg};
      fg-muted:  ${p.fgMuted};
      accent:    ${p.accent};
      accent-fg: ${p.accentFg};
      border-c:  ${p.border};

      background-color: transparent;
      text-color: @fg;
      font: "Noto Sans 10.5";
    }

    window {
      location: southwest;
      anchor: southwest;
      x-offset: 4px;
      y-offset: -42px;
      width: 440px;
      background-color: @bg;
      border: 1px solid;
      border-color: @accent;
      border-radius: 6px;
      padding: 10px;
    }

    mainbox {
      spacing: 8px;
      children: [ inputbar, listview ];
    }

    inputbar {
      background-color: @bg-input;
      border: 1px solid;
      border-color: @border-c;
      border-radius: 4px;
      padding: 7px 10px;
      spacing: 8px;
      children: [ prompt, entry ];
    }

    prompt {
      text-color: @accent;
      font: "Noto Sans Bold 10.5";
    }

    entry {
      placeholder: "Type to filter apps...";
      placeholder-color: @fg-muted;
    }

    listview {
      lines: 10;
      columns: 1;
      fixed-height: true;
      scrollbar: false;
      spacing: 2px;
    }

    element {
      padding: 6px 10px;
      border-radius: 4px;
      spacing: 10px;
      orientation: horizontal;
    }

    element normal.normal {
      background-color: transparent;
      text-color: @fg;
    }

    element selected.normal {
      background-color: @accent;
      text-color: @accent-fg;
    }

    element-icon {
      size: 24px;
    }

    element-text {
      vertical-align: 0.5;
      text-color: inherit;
    }
  '';

  mkKrunnerRasi = p: ''
    /* KRunner-style top-center launcher */

    * {
      bg:        ${p.bg};
      bg-alt:    ${p.bgAlt};
      bg-input:  ${p.bgDark};
      fg:        ${p.fg};
      fg-muted:  ${p.fgMuted};
      accent:    ${p.accent};
      accent-fg: ${p.accentFg};
      border-c:  ${p.border};

      background-color: transparent;
      text-color: @fg;
      font: "Noto Sans 11";
    }

    window {
      location: north;
      anchor: north;
      y-offset: 24px;
      width: 620px;
      background-color: @bg;
      border: 1px solid;
      border-color: @accent;
      border-radius: 6px;
      padding: 10px;
    }

    mainbox {
      spacing: 8px;
      children: [ inputbar, listview ];
    }

    inputbar {
      background-color: @bg-input;
      border: 1px solid;
      border-color: @border-c;
      border-radius: 4px;
      padding: 8px 12px;
      spacing: 10px;
      children: [ prompt, entry ];
    }

    prompt {
      text-color: @accent;
      font: "Noto Sans Bold 11";
    }

    entry {
      placeholder: "Search applications, commands, windows...";
      placeholder-color: @fg-muted;
    }

    listview {
      lines: 7;
      columns: 1;
      fixed-height: false;
      scrollbar: false;
      spacing: 2px;
    }

    element {
      padding: 7px 10px;
      border-radius: 4px;
      spacing: 10px;
      orientation: horizontal;
    }

    element normal.normal {
      background-color: transparent;
      text-color: @fg;
    }

    element selected.normal {
      background-color: @accent;
      text-color: @accent-fg;
    }

    element-icon {
      size: 22px;
    }

    element-text {
      vertical-align: 0.5;
      text-color: inherit;
    }
  '';

  mkDunstrc = p: ''
    # Themed Dunst notifications

    [global]
        monitor = 0
        follow = mouse
        width = 340
        height = (0, 140)
        origin = bottom-right
        offset = (12, 48)
        scale = 0
        notification_limit = 5

        progress_bar = true
        progress_bar_height = 6
        progress_bar_frame_width = 0
        progress_bar_min_width = 150
        progress_bar_max_width = 300

        indicate_hidden = yes
        separator_height = 1
        padding = 10
        horizontal_padding = 12
        frame_width = 1
        frame_color = "${p.accent}"
        separator_color = "${p.border}"
        corner_radius = 6

        font = Noto Sans 10
        line_height = 0
        markup = full
        format = "<b>%s</b>\n%b"
        alignment = left
        vertical_alignment = center
        show_age_threshold = 60
        ellipsize = middle
        ignore_newline = no
        stack_duplicates = true
        hide_duplicate_count = false
        show_indicators = yes

        icon_position = left
        min_icon_size = 24
        max_icon_size = 40
        icon_theme = ${p.icons}
        enable_recursive_icon_lookup = true

        mouse_left_click = do_action, close_current
        mouse_middle_click = close_all
        mouse_right_click = close_current

    [urgency_low]
        background = "${p.bg}"
        foreground = "${p.fgMuted}"
        frame_color = "${p.border}"
        timeout = 4

    [urgency_normal]
        background = "${p.bg}"
        foreground = "${p.fg}"
        frame_color = "${p.accent}"
        timeout = 6

    [urgency_critical]
        background = "${p.bg}"
        foreground = "${p.fg}"
        frame_color = "${p.urgent}"
        timeout = 0
  '';

  mkSakuraConf = p: ''
    [sakura]
    font=JetBrains Mono 10
    scroll_lines=10000
    show_scrollbar=false
    show_always_first_tab=Yes
    closebutton=true
    tabs_on_bottom=false
    less_questions=true
    urgent_bell=false
    audible_bell=false
    blinking_cursor=false
    cursor_type=0
    palette=tango
    last_colorset=1

    colorset1_fore=${p.sakuraFore}
    colorset1_back=${p.sakuraBack}
    colorset1_curs=${p.sakuraCurs}
  '';

  mkXsettingsdConf = p: ''
    Net/ThemeName "${p.gtk}"
    Net/IconThemeName "${p.icons}"
    Gtk/FontName "Noto Sans 10"
    Gtk/CursorThemeName "breeze_cursors"
  '';

  mkGtkSettingsIni = p: ''
    [Settings]
    gtk-theme-name=${p.gtk}
    gtk-icon-theme-name=${p.icons}
    gtk-font-name=Noto Sans 10
    gtk-cursor-theme-name=breeze_cursors
    gtk-cursor-theme-size=24
    gtk-application-prefer-dark-theme=${if p.dark then "1" else "0"}
  '';

  mkQtctConf = p: qtVer: ''
    [Appearance]
    color_scheme_path=${config.xdg.configHome}/qt${qtVer}ct/colors/active-theme.conf
    custom_palette=true
    icon_theme=${p.icons}
    standard_dialogs=default
    style=Breeze

    [Fonts]
    fixed="JetBrains Mono,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    general="Noto Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  '';

  mkQtColorsConf =
    p:
    let
      active = lib.concatStringsSep ", " [
        (qtColor p.fg)
        (qtColor p.bgAlt)
        (qtColor p.border)
        (qtColor p.bgAlt)
        (qtColor p.bgDark)
        (qtColor p.bg)
        (qtColor p.fg)
        (qtColor p.accentFg)
        (qtColor p.fg)
        (qtColor p.bgDark)
        (qtColor p.bg)
        (qtColor p.bgDark)
        (qtColor p.accent)
        (qtColor p.accentFg)
        (qtColor p.accent)
        (qtColor p.urgent)
        (qtColor p.bgAlt)
        "#ff000000"
        (qtColor p.bgAlt)
        (qtColor p.fg)
        (qtAlpha80 p.fg)
      ];
      disabled = lib.concatStringsSep ", " [
        (qtColor p.fgMuted)
        (qtColor p.bg)
        (qtColor p.border)
        (qtColor p.bgAlt)
        (qtColor p.bgDark)
        (qtColor p.bg)
        (qtColor p.fgMuted)
        (qtColor p.accentFg)
        (qtColor p.fgMuted)
        (qtColor p.bgDark)
        (qtColor p.bg)
        (qtColor p.bgDark)
        (qtColor p.border)
        (qtColor p.fgMuted)
        (qtColor p.fgMuted)
        (qtColor p.fgMuted)
        (qtColor p.bgAlt)
        "#ff000000"
        (qtColor p.bgAlt)
        (qtColor p.fgMuted)
        (qtAlpha80 p.fgMuted)
      ];
      inactive = lib.concatStringsSep ", " [
        (qtColor p.fg)
        (qtColor p.bgAlt)
        (qtColor p.border)
        (qtColor p.bgAlt)
        (qtColor p.bgDark)
        (qtColor p.bg)
        (qtColor p.fg)
        (qtColor p.accentFg)
        (qtColor p.fg)
        (qtColor p.bgDark)
        (qtColor p.bg)
        (qtColor p.bgDark)
        (qtColor p.border)
        (qtColor p.fg)
        (qtColor p.accent)
        (qtColor p.urgent)
        (qtColor p.bgAlt)
        "#ff000000"
        (qtColor p.bgAlt)
        (qtColor p.fg)
        (qtAlpha80 p.fg)
      ];
    in
    ''
      [ColorScheme]
      active_colors=${active}
      disabled_colors=${disabled}
      inactive_colors=${inactive}
    '';

  mkPresetBundle =
    name: p:
    pkgs.linkFarm "openbox-preset-${name}" [
      {
        name = "tint2rc";
        path = pkgs.writeText "${name}-tint2rc" (mkTint2rc p);
      }
      {
        name = "kickoff.rasi";
        path = pkgs.writeText "${name}-kickoff.rasi" (mkKickoffRasi p);
      }
      {
        name = "krunner.rasi";
        path = pkgs.writeText "${name}-krunner.rasi" (mkKrunnerRasi p);
      }
      {
        name = "dunstrc";
        path = pkgs.writeText "${name}-dunstrc" (mkDunstrc p);
      }
      {
        name = "sakura.conf";
        path = pkgs.writeText "${name}-sakura.conf" (mkSakuraConf p);
      }
      {
        name = "xsettingsd.conf";
        path = pkgs.writeText "${name}-xsettingsd.conf" (mkXsettingsdConf p);
      }
      {
        name = "gtk-settings.ini";
        path = pkgs.writeText "${name}-gtk-settings.ini" (mkGtkSettingsIni p);
      }
      {
        name = "qt6ct.conf";
        path = pkgs.writeText "${name}-qt6ct.conf" (mkQtctConf p "6");
      }
      {
        name = "qt5ct.conf";
        path = pkgs.writeText "${name}-qt5ct.conf" (mkQtctConf p "5");
      }
      {
        name = "qt-colors.conf";
        path = pkgs.writeText "${name}-qt-colors.conf" (mkQtColorsConf p);
      }
      {
        name = "meta.env";
        path = pkgs.writeText "${name}-meta.env" ''
          PRESET_NAME='${name}'
          OB_THEME='${p.openbox}'
          GTK_THEME='${p.gtk}'
          ICON_THEME='${p.icons}'
          BG_SOLID='${p.wallpaperSolid}'
          DARK='${if p.dark then "1" else "0"}'
        '';
      }
    ];

  presetsDir = pkgs.linkFarm "openbox-theme-presets" (
    lib.mapAttrsToList (name: p: {
      inherit name;
      path = mkPresetBundle name p;
    }) presets
  );

  themeSwitcherScript = pkgs.writeShellScriptBin "ob-theme" ''
    set -euo pipefail

    PRESETS_DIR="${presetsDir}"
    CFG="${config.xdg.configHome}"
    ACTIVE_FILE="$CFG/openbox/.active-preset"

    list_presets() {
      ACTIVE=""
      [ -f "$ACTIVE_FILE" ] && ACTIVE="$(cat "$ACTIVE_FILE")"
      for d in "$PRESETS_DIR"/*; do
        [ -d "$d" ] || continue
        name="$(basename "$d")"
        if [ "$name" = "$ACTIVE" ]; then
          printf '* %s\n' "$name"
        else
          printf '  %s\n' "$name"
        fi
      done | sort
    }

    resolve_preset() {
      req="$1"
      # Exact match
      if [ -d "$PRESETS_DIR/$req" ]; then
        printf '%s' "$req"
        return 0
      fi
      # Friendly aliases & case-insensitive match
      lower="$(printf '%s' "$req" | tr '[:upper:]' '[:lower:]')"
      case "$lower" in
        catppuccin|catppuccin-mocha|mocha) printf '%s' "Catppuccin-Mocha"; return 0 ;;
        nord|nord-openbox-theme|nordic) printf '%s' "Nord"; return 0 ;;
        breeze|breeze-dark) printf '%s' "Breeze-Dark"; return 0 ;;
        arc|arc-darkest|arc-dark) printf '%s' "Arc-Darkest"; return 0 ;;
        dracula) printf '%s' "Dracula"; return 0 ;;
        dracula-noborder|dracula-withoutborder) printf '%s' "Dracula-withoutBorder"; return 0 ;;
      esac
      for d in "$PRESETS_DIR"/*; do
        [ -d "$d" ] || continue
        name="$(basename "$d")"
        if [ "$(printf '%s' "$name" | tr '[:upper:]' '[:lower:]')" = "$lower" ]; then
          printf '%s' "$name"
          return 0
        fi
      done
      return 1
    }

    usage() {
      echo "Usage: ob-theme <preset-name | list | current> [--no-reload]"
      echo ""
      echo "Available full-desktop presets:"
      list_presets
    }

    if [ $# -lt 1 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
      usage
      exit 0
    fi

    case "$1" in
      list)
        list_presets
        exit 0
        ;;
      current)
        if [ -f "$ACTIVE_FILE" ]; then
          cat "$ACTIVE_FILE"
        else
          echo "Breeze-Dark"
        fi
        exit 0
        ;;
    esac

    NO_RELOAD=0
    if [ "''${2:-}" = "--no-reload" ]; then
      NO_RELOAD=1
    fi

    PRESET="$(resolve_preset "$1" || true)"
    if [ -z "$PRESET" ]; then
      echo "Unknown theme preset: $1" >&2
      echo "Run 'ob-theme list' to see available presets." >&2
      exit 1
    fi

    SRC="$PRESETS_DIR/$PRESET"
    # shellcheck disable=SC1090
    . "$SRC/meta.env"

    mkdir -p \
      "$CFG/openbox" \
      "$CFG/tint2" \
      "$CFG/rofi" \
      "$CFG/dunst" \
      "$CFG/sakura" \
      "$CFG/xsettingsd" \
      "$CFG/gtk-3.0" \
      "$CFG/gtk-4.0" \
      "$CFG/qt6ct/colors" \
      "$CFG/qt5ct/colors"

    install -m 0644 "$SRC/tint2rc" "$CFG/tint2/tint2rc"
    install -m 0644 "$SRC/kickoff.rasi" "$CFG/rofi/kickoff.rasi"
    install -m 0644 "$SRC/krunner.rasi" "$CFG/rofi/krunner.rasi"
    install -m 0644 "$SRC/dunstrc" "$CFG/dunst/dunstrc"
    install -m 0644 "$SRC/sakura.conf" "$CFG/sakura/sakura.conf"
    install -m 0644 "$SRC/xsettingsd.conf" "$CFG/xsettingsd/xsettingsd.conf"
    install -m 0644 "$SRC/gtk-settings.ini" "$CFG/gtk-3.0/settings.ini"
    install -m 0644 "$SRC/gtk-settings.ini" "$CFG/gtk-4.0/settings.ini"
    install -m 0644 "$SRC/qt6ct.conf" "$CFG/qt6ct/qt6ct.conf"
    install -m 0644 "$SRC/qt5ct.conf" "$CFG/qt5ct/qt5ct.conf"
    install -m 0644 "$SRC/qt-colors.conf" "$CFG/qt6ct/colors/active-theme.conf"
    install -m 0644 "$SRC/qt-colors.conf" "$CFG/qt5ct/colors/active-theme.conf"
    printf '%s\n' "$PRESET" > "$ACTIVE_FILE"
    printf '%s\n' "$BG_SOLID" > "$CFG/openbox/.bg-solid"

    # Update <theme><name>...</name> inside writable ~/.config/openbox/rc.xml
    RC_FILE="$CFG/openbox/rc.xml"
    if [ -f "$RC_FILE" ]; then
      TMP_RC="$(mktemp "$CFG/openbox/.rc.xml.XXXXXX")"
      awk -v theme="$OB_THEME" '
        /<theme>/ { in_theme = 1 }
        in_theme && /<name>.*<\/name>/ && !done {
          sub(/<name>.*<\/name>/, "<name>" theme "</name>")
          done = 1
        }
        /<\/theme>/ { in_theme = 0 }
        { print }
      ' "$RC_FILE" > "$TMP_RC"
      mv "$TMP_RC" "$RC_FILE"
      chmod 0644 "$RC_FILE"
    fi

    if [ "$NO_RELOAD" -eq 0 ] && [ -n "''${DISPLAY:-}" ]; then
      # Reload Openbox titlebars & menus
      if command -v openbox >/dev/null 2>&1; then
        openbox --reconfigure >/dev/null 2>&1 || true
      fi

      # Live-reload GTK theme + icons in running GTK apps via xsettingsd
      if pgrep -x xsettingsd >/dev/null 2>&1; then
        pkill -HUP -x xsettingsd || true
      elif command -v xsettingsd >/dev/null 2>&1; then
        nohup xsettingsd >/dev/null 2>&1 &
      fi

      # Reload tint2 panels across all screens
      if pgrep -x tint2 >/dev/null 2>&1; then
        pkill -x tint2 || true
        sleep 0.15
        nohup tint2 -c "$CFG/tint2/tint2rc" >/dev/null 2>&1 &
      fi

      # Reload dunst notifications
      if pgrep -x dunst >/dev/null 2>&1; then
        pkill -x dunst || true
        sleep 0.1
        nohup dunst >/dev/null 2>&1 &
        sleep 0.15
      fi

      # Update solid desktop canvas if user has no custom ~/.fehbg wallpaper
      if [ ! -x "$HOME/.fehbg" ] && command -v hsetroot >/dev/null 2>&1; then
        hsetroot -solid "$BG_SOLID" >/dev/null 2>&1 || true
      fi

      if command -v notify-send >/dev/null 2>&1; then
        notify-send "Desktop Theme: $PRESET" "Openbox: $OB_THEME | GTK: $GTK_THEME | Icons: $ICON_THEME" || true
      fi
    fi

    echo "Applied full desktop theme: $PRESET (Openbox=$OB_THEME, GTK=$GTK_THEME, Icons=$ICON_THEME)"
  '';
in
{
  inherit
    catppuccinMochaGtk
    presets
    presetsDir
    resolvePresetName
    themeSwitcherScript
    ;
}
