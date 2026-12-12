{ pkgs, ... }:
{
  stylix = {
    enable = true;
    polarity = "dark";
    enableReleaseChecks = false;

    base16Scheme = "${pkgs.base16-schemes}/share/themes/tokyo-night-dark.yaml";

    targets = {
      qt.enable = false;
      fish.enable = false;
      nixos-icons.enable = false;
      console.colors.enable = false;
    };
  };
}
