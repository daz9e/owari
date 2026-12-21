{ home-manager }:
{ config, lib, pkgs, ... }:
let
  cfg = config.end4;
in
{
  imports = [
    ./nixos.nix
    home-manager.nixosModules.home-manager
  ];

  options.end4 = {
    username = lib.mkOption {
      type = lib.types.str;
      default = "daze";
      description = "The user that receives the end4 home-manager configuration.";
    };
    enableHomeManager = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to configure home-manager for end4.username automatically.";
    };
  };

  config = lib.mkIf cfg.enableHomeManager {
    users.users.${cfg.username}.extraGroups = [ "uinput" "ydotool" ];
    home-manager.useGlobalPkgs = true;
    home-manager.useUserPackages = true;
    home-manager.backupFileExtension = lib.mkDefault "end4-backup";
    home-manager.users.${cfg.username}.imports = [ ./home.nix ];
  };
}
