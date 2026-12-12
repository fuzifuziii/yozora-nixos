{ config, lib, pkgs, ... }:

{
  imports =
    [ 
      ./hardware-configuration.nix
      ./modules
    ];

  nixpkgs.config.allowUnfree = true;
  hardware.enableRedistributableFirmware = true;

  nix.settings = {
    access-tokens = [ "" ];
    experimental-features = [ "nix-command" "flakes" ];
  };

  documentation.nixos.enable = false;
  networking.firewall.enable = false;

  system.stateVersion = "26.11";

}

