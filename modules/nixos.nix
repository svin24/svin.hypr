# Hyprland + Noctalia system side. Pairs with modules/home.nix (user config).
#
#   svin.hypr.enable = true;            # compositor, shell, portals, KDE bits
#   svin.hypr.ly.enable = true;         # optional: Ly with the matching theme
#   svin.hypr.homeManager.enable = true; # optional: wire the user config in
#
# Mutually exclusive with another full desktop's display manager (Plasma, GNOME).
{
  config,
  options,
  pkgs,
  lib,
  ...
}:
let
  inherit (lib)
    mkDefault
    mkEnableOption
    mkIf
    mkOption
    types
    ;

  cfg = config.svin.hypr;
  shared = import ../lib/packages.nix pkgs;
in
{
  imports = [ ./ly.nix ];

  options.svin.hypr = {
    enable = mkEnableOption "Hyprland with Noctalia, uwsm, KWallet and the KDE file manager/portal";

    kwallet.pamServices = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "greetd" ];
      description = ''
        PAM services that unlock KWallet at login (the hyprland.lua autostart
        consumes the socket it sets up). The Ly module adds "ly" itself.
      '';
    };

    homeManager.enable = mkEnableOption ''
      adding the user module (homeModules.default) to every Home Manager user
      with svin.hypr.enable on. Needs the home-manager NixOS module'';
  };

  config = lib.mkMerge [
    (mkIf cfg.enable {
      programs.hyprland = {
        enable = true;
        withUWSM = true;
        xwayland.enable = true;
      };

      # Package only. The shell is started from hyprland.lua via `uwsm app`.
      # recommendedServices: NetworkManager, bluetooth, UPower, power-profiles-daemon.
      programs.noctalia = {
        enable = true;
        recommendedServices.enable = true;
      };

      programs.dconf.enable = true;
      programs.gdk-pixbuf.modulePackages = [ pkgs.librsvg ];
      services.gvfs.enable = true;
      security.polkit.enable = true;

      # KWallet is the keyring (hyprland.lua starts ksecretd), not gnome-keyring.
      services.gnome.gnome-keyring.enable = mkDefault false;
      security.pam.services = lib.genAttrs cfg.kwallet.pamServices (_: {
        kwallet = {
          enable = true;
          package = pkgs.kdePackages.kwallet-pam;
          forceRun = true;
        };
        enableGnomeKeyring = mkDefault false;
      });

      xdg.portal = {
        enable = true;
        extraPortals = [
          pkgs.xdg-desktop-portal-gtk
          pkgs.kdePackages.xdg-desktop-portal-kde
        ];
        config.hyprland = {
          default = [
            "hyprland"
            "gtk"
          ];
          "org.freedesktop.impl.portal.FileChooser" = [ "kde" ];
          "org.freedesktop.impl.portal.Secret" = [ "kwallet" ];
        };
      };

      environment.sessionVariables = {
        NIXOS_OZONE_WL = "1";
        ELECTRON_OZONE_PLATFORM_HINT = "wayland";
      };

      # Run XDG autostart when no desktop environment is doing it (UWSM/WM).
      services.xserver.desktopManager.runXdgAutostartIfNone = mkDefault true;

      fonts.packages = shared.fonts;

      environment.systemPackages =
        shared.tools
        ++ (with pkgs; [
          kitty
          hyprland-guiutils
          adw-gtk3
          lxqt.pavucontrol-qt
        ])
        ++ (with pkgs.kdePackages; [
          # Look (cursor, icons) and the platform theme the Dwm session selects.
          breeze
          breeze-icons
          plasma-integration
          frameworkintegration
          qqc2-desktop-style
          # File manager, archives, thumbnails/protocols.
          dolphin
          ark
          kio
          kio-extras
          # Keyring.
          kwallet
          kwallet-pam
          kwalletmanager
        ]);
    })

    (mkIf cfg.enable {
      assertions = [
        {
          assertion = !cfg.homeManager.enable || options ? home-manager;
          message = "svin.hypr.homeManager.enable needs the home-manager NixOS module (home-manager.nixosModules.default).";
        }
      ];
    })

    # `options ? home-manager` doesn't depend on config, so this is safe when
    # the home-manager NixOS module isn't loaded (mkIf false isn't enough:
    # an undeclared option is an error even then).
    (lib.optionalAttrs (options ? home-manager) {
      home-manager.sharedModules = mkIf (cfg.enable && cfg.homeManager.enable) [
        ./home.nix
        { svin.hypr.enable = mkDefault true; }
      ];
    })
  ];
}
