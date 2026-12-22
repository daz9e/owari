{ home-manager }:
{ config, lib, pkgs, ... }:
let
  cfg = config.owari;
in
{
  imports = [
    ./nixos.nix
    home-manager.nixosModules.home-manager
  ];

  options.owari = {
    enableHomeManager = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to configure home-manager for owari.username automatically.";
    };
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = cfg.enableHomeManager -> cfg.username != null;
          message = "Set owari.username to your user name, or set owari.enableHomeManager to false.";
        }
      ];
    }
    (lib.mkIf cfg.enableHomeManager {
      home-manager.useGlobalPkgs = true;
      home-manager.useUserPackages = true;
      home-manager.backupFileExtension = lib.mkDefault "owari-backup";
      home-manager.users = lib.mkIf (cfg.username != null) {
        ${cfg.username}.imports = [ ./home.nix ];
      };
    })
  ];
}
