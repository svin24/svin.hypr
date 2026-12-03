# Shared Dwm / suckless palette for the Hyprland desktop stack.
# Hex values are RRGGBB without '#'. Helpers produce Hyprland / Ly / GTK / Noctalia formats.
{ lib }:
let
  inherit (lib)
    mapAttrs
    toLower
    ;

  hash = hex: "#${toLower hex}";
  argb = alpha: hex: "0x${toLower alpha}${toLower hex}";
  # Ly colors are 0xSSRRGGBB; SS=00 normal, 01 bold.
  ly = hex: "0x00${toLower hex}";
  lyBold = hex: "0x01${toLower hex}";

  hashedTerminal = t: {
    background = hash t.background;
    foreground = hash t.foreground;
    cursor = hash t.cursor;
    cursorText = hash t.cursorText;
    selectionBg = hash t.selectionBg;
    selectionFg = hash t.selectionFg;
    normal = mapAttrs (_: hash) t.normal;
    bright = mapAttrs (_: hash) t.bright;
  };

  noctaliaVariant = v: {
    mPrimary = hash v.primary;
    mOnPrimary = hash v.onPrimary;
    mSecondary = hash v.secondary;
    mOnSecondary = hash v.onSecondary;
    mTertiary = hash v.tertiary;
    mOnTertiary = hash v.onTertiary;
    mError = hash v.error;
    mOnError = hash v.onError;
    mSurface = hash v.surface;
    mOnSurface = hash v.onSurface;
    mSurfaceVariant = hash v.surfaceVariant;
    mOnSurfaceVariant = hash v.onSurfaceVariant;
    mOutline = hash v.outline;
    mShadow = hash v.shadow;
    mHover = hash v.hover;
    mOnHover = hash v.onHover;
    terminal = hashedTerminal v.terminal;
  };
in
rec {
  inherit
    hash
    argb
    ly
    lyBold
    ;

  # Dark mode. Also drives Hyprland, Ly and GTK (no light variant there).
  dark = {
    primary = "005577";
    onPrimary = "eeeeee";
    secondary = "888888";
    onSecondary = "222222";
    tertiary = "d0a36b";
    onTertiary = "222222";
    error = "cc6666";
    onError = "222222";
    surface = "222222";
    onSurface = "eeeeee";
    surfaceVariant = "2a2a2a";
    onSurfaceVariant = "bbbbbb";
    outline = "444444";
    shadow = "111111";
    hover = "333333";
    onHover = "eeeeee";
    # Kitty (and other term templates) via Noctalia templates-apply
    terminal = {
      background = "222222";
      foreground = "eeeeee";
      cursor = "005577";
      cursorText = "eeeeee";
      selectionBg = "005577";
      selectionFg = "eeeeee";
      normal = {
        black = "222222";
        red = "cc6666";
        green = "88b090";
        yellow = "d0a36b";
        blue = "005577";
        magenta = "887799";
        cyan = "669999";
        white = "bbbbbb";
      };
      bright = {
        black = "444444";
        red = "cc6666";
        green = "88b090";
        yellow = "d0a36b";
        blue = "2277aa";
        magenta = "9988aa";
        cyan = "77aaaa";
        white = "eeeeee";
      };
    };
  };

  # Noctalia light mode only (Super+Shift+T). Same role names as `dark`.
  light = {
    primary = "005577";
    onPrimary = "ffffff";
    secondary = "666666";
    onSecondary = "ffffff";
    tertiary = "a07030";
    onTertiary = "ffffff";
    error = "aa4444";
    onError = "ffffff";
    surface = "eeeeee";
    onSurface = "222222";
    surfaceVariant = "e4e4e4";
    onSurfaceVariant = "555555";
    outline = "aaaaaa";
    shadow = "cccccc";
    hover = "dddddd";
    onHover = "222222";
    terminal = {
      background = "eeeeee";
      foreground = "222222";
      cursor = "005577";
      cursorText = "ffffff";
      selectionBg = "005577";
      selectionFg = "ffffff";
      normal = {
        black = "222222";
        red = "aa4444";
        green = "557755";
        yellow = "a07030";
        blue = "005577";
        magenta = "665577";
        cyan = "447777";
        white = "bbbbbb";
      };
      bright = {
        black = "666666";
        red = "cc6666";
        green = "88b090";
        yellow = "d0a36b";
        blue = "2277aa";
        magenta = "887799";
        cyan = "669999";
        white = "222222";
      };
    };
  };

  # Compositor shortcuts (hyprland.lua).
  accent = dark.primary;
  outline = dark.outline;
  surface = dark.surface;
  shadowAlpha = "aa";

  hypr = {
    accent = hash accent;
    outline = hash outline;
    surface = hash surface;
    shadow = argb shadowAlpha surface;
  };

  # Ly greeter (modules/ly.nix). Values must stay strings so the INI keeps 0x.
  lySettings = {
    bg = ly dark.surface;
    fg = ly dark.onSurface;
    border_fg = ly dark.primary;
    error_bg = ly dark.surface;
    error_fg = lyBold dark.error;
    cmatrix_fg = ly dark.primary;
    cmatrix_head_col = ly dark.onSurface;
    colormix_col1 = ly dark.primary;
    colormix_col2 = ly dark.surface;
    colormix_col3 = ly dark.outline;
    doom_top_color = ly dark.primary;
    doom_middle_color = ly dark.outline;
    doom_bottom_color = ly dark.onSurface;
    gameoflife_fg = ly dark.primary;
  };

  # Noctalia bar/launcher/lock (`programs.noctalia.customPalettes.Dwm`).
  noctaliaPalette = {
    dark = noctaliaVariant dark;
    light = noctaliaVariant light;
  };

  # GTK 3/4 user CSS (Adwaita named colors).
  gtkCss = ''
    @define-color accent_color ${hash dark.primary};
    @define-color accent_bg_color ${hash dark.primary};
    @define-color accent_fg_color ${hash dark.onPrimary};
    @define-color window_bg_color ${hash dark.surface};
    @define-color window_fg_color ${hash dark.onSurface};
    @define-color view_bg_color ${hash dark.surface};
    @define-color view_fg_color ${hash dark.onSurface};
    @define-color headerbar_bg_color ${hash dark.surface};
    @define-color headerbar_fg_color ${hash dark.onSurface};
    @define-color theme_bg_color ${hash dark.surface};
    @define-color theme_fg_color ${hash dark.onSurface};
    @define-color theme_selected_bg_color ${hash dark.primary};
    @define-color theme_selected_fg_color ${hash dark.onPrimary};
    @define-color error_color ${hash dark.error};
  '';
}
