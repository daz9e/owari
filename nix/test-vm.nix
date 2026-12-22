{ modulesPath, lib, pkgs, ... }:
{
  imports = [
    "${modulesPath}/virtualisation/qemu-vm.nix"
  ];

  owari.username = "demo";

  users.users.demo = {
    isNormalUser = true;
    uid = 1000;
    extraGroups = [ "wheel" "video" "audio" "input" "uinput" "networkmanager" "dialout" ];
    initialPassword = "demo";
  };

  security.sudo.wheelNeedsPassword = false;

  services.getty.autologinUser = "demo";

  virtualisation = {
    memorySize = 4096;
    cores = 4;
    diskSize = 8192;
    graphics = true;
  };

  # Helpful for nested testing inside the VM.
  environment.systemPackages = with pkgs; [
    xvfb
    imagemagick
    grim
  ];

  system.stateVersion = "25.11";
}
