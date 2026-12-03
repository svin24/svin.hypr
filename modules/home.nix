# Hyprland user config (Noctalia, KWallet, portals, scripts, GTK/Qt theme).
#
# Works on NixOS and on other distros with standalone Home Manager:
#
#   svin.hypr.enable = true;
#
# On NixOS the binaries come from nixosModules.default (or from this module's
# home.packages). On another distro, set `svin.hypr.nonNixOS.enable = true`:
# the compositor, Noctalia, kitty, PAM and Qt plugins then have to come from
# the distro's package manager (Nix's copies can't use the system PAM stack,
# so e.g. Noctalia's lock screen would not unlock), and this module only
# writes config.
#
# Session env goes to ~/.config/uwsm/env only, so other desktop logins
# (Plasma, GNOME) are untouched. Theming (svin.hypr.theming.enable) is
# selected by that same env, for the same reason.
{
  config,
  pkgs,
  lib,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkMerge
    mkOption
    types
    ;

  cfg = config.svin.hypr;
  foreign = cfg.nonNixOS.enable;
  theming = cfg.theming.enable;

  colors = import ../lib/colors.nix { inherit lib; };
  shared = import ../lib/packages.nix pkgs;
  aether = pkgs.callPackage ../pkgs/aether.nix { };

  # Where the binaries live: Nix store paths on NixOS, distro paths otherwise.
  pamKwalletInit =
    if foreign then
      "/usr/libexec/pam_kwallet_init"
    else
      "${pkgs.kdePackages.kwallet-pam}/libexec/pam_kwallet_init";
  ksecretd = if foreign then "/usr/bin/ksecretd" else lib.getExe' pkgs.kdePackages.kwallet "ksecretd";
  adwGtk3Dark =
    if foreign then
      "/usr/share/themes/adw-gtk3-dark"
    else
      "${pkgs.adw-gtk3}/share/themes/adw-gtk3-dark";

  monitorsLua = lib.concatMapStringsSep "\n" (
    m:
    "hl.monitor({ "
    + lib.concatStringsSep ", " (
      lib.mapAttrsToList (
        k: v: "${k} = ${if builtins.isString v then builtins.toJSON v else toString v}"
      ) m
    )
    + " })"
  ) cfg.monitors;

  hyprlandLua = pkgs.writeText "hyprland.lua" (
    lib.replaceStrings
      [
        "@pamKwalletInit@"
        "@ksecretd@"
        "@accent@"
        "@outline@"
        "@surface@"
        "@shadow@"
        "@monitors@"
        "@monitorOutputs@"
      ]
      [
        pamKwalletInit
        ksecretd
        colors.hypr.accent
        colors.hypr.outline
        colors.hypr.surface
        colors.hypr.shadow
        monitorsLua
        (lib.concatMapStringsSep ", " (m: builtins.toJSON m.output) cfg.monitors)
      ]
      (builtins.readFile ../files/hypr/hyprland.lua)
    + lib.optionalString (cfg.extraLua != "") "\n${cfg.extraLua}\n"
  );

  noctaliaConfig = pkgs.writeText "noctalia-config.toml" (
    lib.replaceStrings
      [ "@home@" "@wallpaperDirectory@" ]
      [ config.home.homeDirectory cfg.wallpaperDirectory ]
      (builtins.readFile ../files/noctalia/config.toml)
  );

  kwriteconfig = lib.getExe' pkgs.kdePackages.kconfig "kwriteconfig6";

  # Hyprland session env, written to uwsm/env only.
  sessionEnv = {
    # GTK apps (Firefox etc.) open file dialogs through the portal, which is
    # the KDE one (xdg-desktop-portal/hyprland-portals.conf).
    GTK_USE_PORTAL = "1";
    GDK_DEBUG = "portals";
    QT_QPA_PLATFORM = "wayland;xcb";
    QT_AUTO_SCREEN_SCALE_FACTOR = "1";
    QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
    XDG_SESSION_TYPE = "wayland";
    ELECTRON_OZONE_PLATFORM_HINT = "wayland";
    NIXOS_OZONE_WL = "1";
  };
  themeEnv = {
    GTK_THEME = "Dwm";
    # KDE's platform theme (plasma-integration): Qt/KDE apps read kdeglobals,
    # so they match Plasma (qt6ct left Dolphin white).
    QT_QPA_PLATFORMTHEME = "kde";
    QT_STYLE_OVERRIDE = "";
    XCURSOR_THEME = "breeze_cursors";
    XCURSOR_SIZE = "24";
    HYPRCURSOR_SIZE = "24";
  };
in
{
  options.svin.hypr = {
    enable = mkEnableOption "the svin Hyprland user config (Noctalia, kitty, KWallet, portals, scripts)";

    nonNixOS = {
      enable = mkEnableOption ''
        running on a distro other than NixOS. The programs themselves
        (Hyprland, uwsm, Noctalia, kitty, KWallet PAM, Qt plugins) come from
        the distro, and this module only writes config. Without it the
        packages come from Nix'';

      systemPackages = mkOption {
        type = types.listOf types.str;
        description = ''
          Distro package names the config expects. Printed once, on the first
          switch, as a reminder. Nothing is checked or installed.
          Defaults are Fedora names.
        '';
        default = [
          "noctalia"
          "kitty"
          "hyprland"
          "uwsm"
          "hyprland-guiutils"
          "xdg-desktop-portal-hyprland"
          "xdg-desktop-portal-gtk"
          "plasma-breeze-qt6"
          "plasma-integration"
          "adw-gtk3-theme"
          "pam-kwallet"
          "dolphin"
          "ark"
          "xdg-desktop-portal-kde"
          "gvfs"
          "pavucontrol-qt"
          "tuned-ppd"
        ];
      };
    };

    theming.enable = mkOption {
      type = types.bool;
      default = !foreign;
      defaultText = lib.literalExpression "!config.svin.hypr.nonNixOS.enable";
      description = ''
        GTK/Qt/cursor theme for the Hyprland session, selected by env vars in
        uwsm/env (GTK_THEME, QT_QPA_PLATFORMTHEME, XCURSOR_*) so another
        desktop login keeps its own look. Writes the GTK theme "Dwm"
        (adw-gtk3-dark plus the lib/colors.nix palette) to
        ~/.local/share/themes/Dwm. Qt uses the KDE platform theme.
        On by default on NixOS, off on other distros.
      '';
    };

    monitors = mkOption {
      type = with types; listOf (attrsOf (either str number));
      default = [
        {
          output = "eDP-1";
          mode = "1920x1080";
          position = "0x0";
          scale = 1.0;
        }
      ];
      example = lib.literalExpression ''
        [
          { output = "desc:AOC 2790WG5 0x000071F7"; mode = "1920x1080@144"; position = "0x180"; scale = 1; }
          { output = "DP-1"; mode = "2560x1440@180"; position = "1920x0"; scale = 1; bitdepth = 10; cm = "hdr"; }
        ]
      '';
      description = ''
        Monitor rules. Each entry becomes one hl.monitor({ ... }) line in
        hyprland.lua. `output` is a connector ("DP-1") or
        "desc:<hyprctl monitors description>", which survives connectors being
        renumbered. The k-th entry also owns workspaces (k-1)*10+1 to
        (k-1)*10+9, named "1" to "9".
      '';
    };

    wallpaperDirectory = mkOption {
      type = types.str;
      default = "${config.home.homeDirectory}/Pictures/Wallpapers";
      defaultText = lib.literalExpression ''"''${config.home.homeDirectory}/Pictures/Wallpapers"'';
      description = "Directory Noctalia reads wallpapers from.";
    };

    extraLua = mkOption {
      type = types.lines;
      default = "";
      description = "Lua appended to hyprland.lua (per-host binds, window rules, devices).";
    };
  };

  config = mkIf cfg.enable (mkMerge [
    {
      # Config only on non-NixOS: binaries come from the distro.
      programs.noctalia = {
        enable = true;
        package = mkIf foreign null;
        # Config is seeded as a writable file below so templates/scripts can edit it.
        settings = { };
        checkConfig = false;
        systemd.enable = false;
        customPalettes.Dwm = colors.noctaliaPalette;
      };

      programs.kitty = {
        enable = true;
        package = mkIf foreign null;
        font.name = "JetBrains Mono NL";
        extraConfig = ''
          include themes/noctalia.conf
        '';
      };

      fonts.fontconfig.enable = true;
      home.packages = shared.tools ++ shared.fonts ++ [ aether ];

      xdg.configFile = {
        "hypr/hyprland.lua".source = hyprlandLua;
        "hypr/hyprland.conf".source = ../files/hypr/hyprland.conf;
        "autostart/org.fcitx.Fcitx5.desktop".text = ''
          [Desktop Entry]
          Hidden=true
        '';
        # Noctalia's Wi-Fi/Bluetooth panels replace these tray applets.
        "autostart/nm-applet.desktop".text = ''
          [Desktop Entry]
          Hidden=true
        '';
        "autostart/blueman.desktop".text = ''
          [Desktop Entry]
          Hidden=true
        '';
        "scripts/hypr-layout-toggle" = {
          source = ../files/scripts/hypr-layout-toggle;
          executable = true;
        };
        "scripts/noctalia-bar-autohide-toggle" = {
          source = ../files/scripts/noctalia-bar-autohide-toggle;
          executable = true;
        };
        # Only uwsm reads this, so none of it reaches another desktop login or
        # plain shells (home.sessionVariables / environment.d would).
        "uwsm/env".text = ''
          . "${config.home.sessionVariablesPackage}/etc/profile.d/hm-session-vars.sh"
        ''
        + lib.concatStrings (
          lib.mapAttrsToList (n: v: "export ${n}=${lib.escapeShellArg v}\n") (
            sessionEnv // lib.optionalAttrs theming themeEnv
          )
        );
        "xdg-desktop-portal/hyprland-portals.conf".source =
          ../files/xdg-desktop-portal/hyprland-portals.conf;
        "chromium-flags.conf".source = ../files/keyring/chromium-flags.conf;
        "brave-flags.conf".source = ../files/keyring/chromium-flags.conf;
        "chrome-flags.conf".source = ../files/keyring/chromium-flags.conf;
        "google-chrome-flags.conf".source = ../files/keyring/chromium-flags.conf;
      };

      xdg.dataFile."dbus-1/services/org.freedesktop.secrets.service".text = ''
        [D-BUS Service]
        Name=org.freedesktop.secrets
        Exec=${ksecretd}
      '';

      # Seed a writable copy so Noctalia templates and helper scripts can edit it.
      # Rebuilt from the flake on each switch.
      home.activation.hyprlandMutableDots = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        dest="${config.xdg.configHome}/noctalia/config.toml"
        mkdir -p "$(dirname "$dest")"
        if [ -L "$dest" ]; then
          rm -f "$dest"
        fi
        cp -f ${noctaliaConfig} "$dest"
        chmod u+w "$dest"
      '';

      # Dolphin opens folders. One key written into the existing mimeapps.list
      # (Plasma also writes it). Without it kitty-open.desktop from Nix wins.
      home.activation.hyprlandFileManager = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${kwriteconfig} --file mimeapps.list --group "Default Applications" \
          --key inode/directory org.kde.dolphin.desktop
      '';

      # Wallet keys written in place (like the Plasma module) so KDE keeps
      # owning ~/.config/kwalletrc. Keeps the wallet open for Chromium & co.
      home.activation.hyprlandKwallet = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        for kv in "Enabled true" "First Use false" "Close When Idle false" \
                  "Close on Screensaver false" "Leave Open true" "Prompt on Open false"; do
          key="''${kv% *}"
          run ${kwriteconfig} --file kwalletrc --group Wallet --key "$key" "''${kv##* }"
        done
        run ${kwriteconfig} --file kwalletrc --group org.freedesktop.secrets --key apiEnabled true
      '';
    }

    (mkIf foreign {
      # First switch with this module on: print what the distro side needs.
      # Only a notice; nothing is checked or installed. Delete the marker to see it again.
      home.activation.hyprlandSystemDeps = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        marker="${config.xdg.stateHome}/svin-hypr/deps-shown"
        if [ ! -e /etc/NIXOS ] && [ ! -e "$marker" ]; then
          noteEcho "svin.hypr needs these system packages (Fedora names by default):"
          noteEcho "  ${lib.concatStringsSep " " cfg.nonNixOS.systemPackages}"
          noteEcho "Fedora has no hyprland/uwsm packages in the main repos; the wiki's COPR has 0.57+ (Lua API):"
          noteEcho "  sudo dnf copr enable lionheartp/Hyprland"
          noteEcho "Then pick \"Hyprland (uwsm-managed)\" at the login screen."
          run mkdir -p "$(dirname "$marker")"
          run touch "$marker"
        fi
      '';
    })

    (mkIf theming {
      # GTK theme "Dwm" = adw-gtk3-dark + the colors.nix palette. It lives in
      # its own theme dir and only GTK_THEME (uwsm/env) selects it, so
      # Plasma's gtk.css, settings.ini and GSettings stay untouched.
      xdg.dataFile = {
        "themes/Dwm/index.theme".text = ''
          [Desktop Entry]
          Type=X-GNOME-Metatheme
          Name=Dwm
        '';
        "themes/Dwm/gtk-3.0/gtk.css".text = ''
          @import url("file://${adwGtk3Dark}/gtk-3.0/gtk.css");
        ''
        + colors.gtkCss;
        "themes/Dwm/gtk-4.0/gtk.css".text = ''
          @import url("file://${adwGtk3Dark}/gtk-4.0/gtk.css");
        ''
        + colors.gtkCss;
      };
    })
  ]);
}
