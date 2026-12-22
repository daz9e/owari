{
  description = "end4 dotfiles ported to niri, with NixOS and home-manager support";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, ... }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      homeModule = import ./nix/home.nix;
      systemModule = import ./nix/nixos.nix;
      fullModule = import ./nix/nixos-full.nix { inherit home-manager; };
    in
    {
      nixosModules = {
        default = fullModule;
        full = fullModule;
        system = systemModule;
      };

      homeManagerModules = {
        default = homeModule;
        end4 = homeModule;
      };

      packages = forAllSystems (pkgs: {
        quickshell-end4 = pkgs.callPackage ./nix/quickshell.nix { };
        end4-python-env = pkgs.callPackage ./nix/python-env.nix { };
        end4-dictation-env = pkgs.callPackage ./nix/dictation-env.nix { };
        default = pkgs.callPackage ./nix/quickshell.nix { };
      });

      checks = forAllSystems (pkgs: {
        greeter = import ./nix/test-greeter.nix { inherit pkgs systemModule; };
      });

      nixosConfigurations.end4-vm = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        modules = [
          fullModule
          ./nix/test-vm.nix
        ];
      };
    };
}
