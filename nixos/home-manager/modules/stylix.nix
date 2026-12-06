{ pkgs, config, ... }:

{
  stylix.targets = {
    kitty.enable = false;
    fish.enable = false;
    nixos-icons.enable = false;
  };
}

