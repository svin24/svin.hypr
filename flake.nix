{
  description = "svin.hypr: Hyprland + Noctalia desktop config as NixOS and Home Manager modules";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Only used by `checks`; consumers bring their own Home Manager.
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      # Throwaway configs for `nix flake check`.
      testHome =
        extra:
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            self.homeModules.default
            {
              home.username = "tester";
              home.homeDirectory = "/home/tester";
              home.stateVersion = "26.05";
              svin.hypr.enable = true;
            }
            extra
          ];
        };

      testNixos = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          self.nixosModules.default
          home-manager.nixosModules.default
          {
            boot.loader.grub.enable = false;
            fileSystems."/" = {
              device = "none";
              fsType = "tmpfs";
            };
            nixpkgs.config.allowUnfree = true;
            users.users.tester.isNormalUser = true;
            home-manager.users.tester.home.stateVersion = "26.05";
            system.stateVersion = "26.05";
            svin.hypr = {
              enable = true;
              ly.enable = true;
              homeManager.enable = true;
            };
          }
        ];
      };
    in
    {
      # System side: Hyprland, Noctalia, portals, KDE file manager, KWallet PAM.
      # `svin.hypr.ly.enable` adds Ly with the matching theme.
      nixosModules.default = ./modules/nixos.nix;

      # User side: hyprland.lua, Noctalia config, kitty, scripts, GTK/Qt theme.
      # Works standalone on any distro with `svin.hypr.nonNixOS.enable`.
      homeModules.default = ./modules/home.nix;

      packages.${system}.aether = pkgs.callPackage ./pkgs/aether.nix { };

      checks.${system} = {
        home-nixos = (testHome { }).activationPackage;
        home-nonnixos =
          (testHome {
            svin.hypr.nonNixOS.enable = true;
          }).activationPackage;
        # Evaluates the whole system without building it (the context is
        # discarded so the check doesn't depend on building the toplevel).
        nixos = pkgs.writeText "svin-hypr-nixos-drv" (
          builtins.unsafeDiscardStringContext testNixos.config.system.build.toplevel.drvPath
        );
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
