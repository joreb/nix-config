{
  description = "Reproducible Linux environment with Nix Flakes, Home Manager, and Homebrew";

  inputs = {
    # Track nixos-unstable for up-to-date CLI and dev packages.
    # For stricter stability, pin to a release branch such as:
    # nixpkgs.url = "github:nixos/nixpkgs/nixos-25.11";
    # home-manager.url = "github:nix-community/home-manager/release-25.11";
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Declarative Flatpak management inside Home Manager (zero nixGL/Mesa headaches on non-NixOS)
    nix-flatpak.url = "github:gmodena/nix-flatpak";

    # Personal Narayam (Paperclip fork) local workspace (OpenCode + Ollama + Antigravity)
    narayam-config = {
      url = "github:joreb/narayam-config";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Minimalist Openbox window decoration theme collection
    openbox-themes = {
      url = "github:addy-dclxvi/openbox-theme-collections";
      flake = false;
    };

    # Forked Openbox theme collection (terroo/openbox-themes)
    openbox-themes-terroo = {
      url = "github:joreb/openbox-themes";
      flake = false;
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      nix-flatpak,
      narayam-config,
      openbox-themes,
      openbox-themes-terroo,
      ...
    }:
    let
      # Edit these values to match your user identity before switching.
      user = {
        username = "jsr";
        homeDirectory = "/home/jsr";
        gitName = "joseph rebeirro";
        gitEmail = "joseph.rebeirro@gmail.com";
        # Keep this pinned to the release you originally initialized with.
        stateVersion = "25.11";
      };

      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      forAllSystems = f: nixpkgs.lib.genAttrs supportedSystems (system: f nixpkgs.legacyPackages.${system});

      mkHome =
        {
          system,
          username ? user.username,
          homeDirectory ? user.homeDirectory,
        }:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
        in
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = {
            inherit
              system
              narayam-config
              openbox-themes
              openbox-themes-terroo
              ;
            user = user // {
              inherit username homeDirectory;
            };
          };
          modules = [
            nix-flatpak.homeManagerModules.nix-flatpak
            ./home
          ];
        };
    in
    {
      homeConfigurations = {
        # Default target for x86_64 Linux (used by `home-manager switch --flake .#jsr`)
        "${user.username}" = mkHome { system = "x86_64-linux"; };

        # Explicit architecture targets for transferring across x86_64 and ARM64 Linux hosts
        "${user.username}@x86_64-linux" = mkHome { system = "x86_64-linux"; };
        "${user.username}@aarch64-linux" = mkHome { system = "aarch64-linux"; };
      };

      # Format Nix files with `nix fmt`
      formatter = forAllSystems (pkgs: pkgs.nixfmt);

      # Optional dev shell for linting/formatting this config (`nix develop`)
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            nixfmt
            statix
            deadnix
            shellcheck
            shfmt
          ];
        };
      });
    };
}
