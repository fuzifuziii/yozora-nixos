{ pkgs, ... }:
{
  stylix = {
    enable = true;
    polarity = "dark";

    base16Scheme = "${pkgs.base16-schemes}/share/themes/tokyo-night-dark.yaml";

    targets = {
      fish.enable = false;
      nixos-icons.enable = false;
      console.colors.enable = false;
    };
  };
}
