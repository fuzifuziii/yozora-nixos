{ pkgs, config, ... }:

{
  stylix = {
    targets = {
      qt.enable = false;
      kitty.enable = false;
      fish.enable = false;
      nixos-icons.enable = false;
    };
  };
}
