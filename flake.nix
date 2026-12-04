{
  # Dosage: One 'nixos-rebuild switch' daily or as needed for restlessness.
  # Side effects: May include excessive reading of the Nixpkgs manual and
  # an irrational hatred of imperative file changes.
  description = "Therapeutic NixOS for a recovering distro-hopper";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix.url = "github:ryantm/agenix";
    sops-nix.url = "github:Mic92/sops-nix";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nvf = {
      url = "github:NotAShelf/nvf";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Noctalia desktop shell (v5) - home-manager module (programs.noctalia)
    # needed so Stylix's `stylix.targets.noctalia` has an option to theme.
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Nix on the phone. Termux-the-terminal-emulator, none of Termux-the-distro.
    nix-on-droid = {
      url = "github:nix-community/nix-on-droid";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # Monitor Configurator for Hyprland
    monique.url = "github:ToRvaLDz/monique";

    # git-today
    git-today.url = "github:bitSheriff/git-today";

    # calinator, calendar for the terminal
    calinator = {
      url = "github:smanookian/calinator";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # my own flakes
    my-flakes.url = "github:bitSheriff/my-flakes";

    # treefmt-nix for formatting
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      nixos-hardware,
      sops-nix,
      nvf,
      disko,
      treefmt-nix,
      nix-on-droid,
      ...
    }@inputs:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
      treefmtEval = forAllSystems (
        system:
        treefmt-nix.lib.evalModule nixpkgs.legacyPackages.${system} {
          projectRootFile = "flake.nix";
          programs.nixfmt.enable = true;
          programs.rustfmt.enable = true;
        }
      );
    in
    {
      formatter = forAllSystems (system: treefmtEval.${system}.config.build.wrapper);
      templates = import ./templates;

      # The bootstrap script, runnable without an installed system:
      # `nix run github:bitSheriff/dotfiles#nixos-anywhere` (e.g. from the
      # NixOS installer). See ./scrips.nix. Linux only, its install tools
      # don't exist on darwin.
      packages =
        nixpkgs.lib.genAttrs (builtins.filter (nixpkgs.lib.hasSuffix "-linux") supportedSystems)
          (system: {
            inherit (import ./.nix/scrips.nix { pkgs = nixpkgs.legacyPackages.${system}; })
              nixos-anywhere
              sops-update-keys
              sops-rotate-keys
              setup-android
              ;
          });

      apps = forAllSystems (
        system:
        let
          scripts = import ./.nix/scrips.nix { pkgs = nixpkgs.legacyPackages.${system}; };
        in
        {
          update-keys = {
            type = "app";
            program = "${scripts.sops-update-keys}/bin/sops-update-keys";
          };
          rotate-keys = {
            type = "app";
            program = "${scripts.sops-rotate-keys}/bin/sops-rotate-keys";
          };
          setup-android = {
            type = "app";
            program = "${scripts.setup-android}/bin/setup-android";
          };
        }
      );

      #############  PIXEL PHONE (nix-on-droid)  #############
      # Build with `nix-on-droid switch --flake .#android` on the phone, or
      # `just android` from a machine that can reach it.
      nixOnDroidConfigurations.android = nix-on-droid.lib.nixOnDroidConfiguration {
        pkgs = import nixpkgs {
          system = "aarch64-linux";
          # nix-on-droid patches a handful of packages (proot, the bootstrap
          # tools) and expects its own overlay to be applied.
          overlays = [ nix-on-droid.overlays.default ];
        };
        modules = [ ./hosts/android ];
      };

      checks = forAllSystems (system: {
        formatting = treefmtEval.${system}.config.build.check self;
      });

      nixosConfigurations = {

        #############  DESKTOP  #############
        rhodos = nixpkgs.lib.nixosSystem {
          specialArgs = {
            inherit inputs;
            activeUsers = [ "benjamin" ];
            dotfiles_path = "/home/benjamin/code/dotfiles";
          };
          modules = [
            home-manager.nixosModules.home-manager
            nvf.nixosModules.default
            disko.nixosModules.disko
            inputs.stylix.nixosModules.stylix
            # Feature flags (cfg.*)
            ./cfg.nix
            # Host Configuration
            ./hosts/rhodos
            # Overlays
            { nixpkgs.overlays = [ (import ./overlays inputs) ]; }
            (
              {
                activeUsers,
                inputs,
                ...
              }:
              {
                imports = [
                  (nixpkgs.lib.optionalAttrs (nixpkgs.lib.elem "benjamin" activeUsers) (import ./users/benjamin.nix))
                  (nixpkgs.lib.optionalAttrs (nixpkgs.lib.elem "guest" activeUsers) (import ./users/guest.nix))
                ];
                home-manager.useGlobalPkgs = true;
                home-manager.useUserPackages = true;
                home-manager.backupFileExtension = "backup";
                home-manager.extraSpecialArgs = { inherit inputs activeUsers; };
              }
            )
          ];
        };

        #############  FRAMEWORK LAPTOP 13"  #############
        delos = nixpkgs.lib.nixosSystem {
          specialArgs = {
            inherit inputs;
            activeUsers = [ "benjamin" ];
            dotfiles_path = "/home/benjamin/code/dotfiles";
          };
          modules = [
            nixos-hardware.nixosModules.framework-13-7040-amd
            home-manager.nixosModules.home-manager
            nvf.nixosModules.default
            disko.nixosModules.disko
            inputs.stylix.nixosModules.stylix
            # Feature flags (cfg.*)
            ./cfg.nix
            # Host Configuration
            ./hosts/delos
            # Overlays
            { nixpkgs.overlays = [ (import ./overlays inputs) ]; }
            (
              {
                activeUsers,
                inputs,
                ...
              }:
              {
                imports = [
                  (nixpkgs.lib.optionalAttrs (nixpkgs.lib.elem "benjamin" activeUsers) (import ./users/benjamin.nix))
                  (nixpkgs.lib.optionalAttrs (nixpkgs.lib.elem "guest" activeUsers) (import ./users/guest.nix))
                ];
                home-manager.useGlobalPkgs = true;
                home-manager.useUserPackages = true;
                home-manager.backupFileExtension = "backup";
                home-manager.extraSpecialArgs = { inherit inputs activeUsers; };
              }
            )
          ];
        };

        #############  LENOVO LEGION  #############
        makedon = nixpkgs.lib.nixosSystem {
          specialArgs = {
            inherit inputs;
            activeUsers = [ "benjamin" ];
            dotfiles_path = "/home/benjamin/code/dotfiles";
          };
          modules = [
            home-manager.nixosModules.home-manager
            nvf.nixosModules.default
            disko.nixosModules.disko
            inputs.stylix.nixosModules.stylix
            # Feature flags (cfg.*)
            ./cfg.nix
            # Host Configuration
            ./hosts/makedon
            # Overlays
            { nixpkgs.overlays = [ (import ./overlays inputs) ]; }
            (
              {
                activeUsers,
                inputs,
                ...
              }:
              {
                imports = [
                  (nixpkgs.lib.optionalAttrs (nixpkgs.lib.elem "benjamin" activeUsers) (import ./users/benjamin.nix))
                  (nixpkgs.lib.optionalAttrs (nixpkgs.lib.elem "guest" activeUsers) (import ./users/guest.nix))
                ];
                home-manager.useGlobalPkgs = true;
                home-manager.useUserPackages = true;
                home-manager.backupFileExtension = "backup";
                home-manager.extraSpecialArgs = { inherit inputs activeUsers; };
              }
            )
          ];
        };

        #############  #############  #############
      };
    };
}
