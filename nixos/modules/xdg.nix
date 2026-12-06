{ pkgs, ... }:
{
  xdg.portal = {
    enable = true;
    config = {
      common = {
        default = [ "hyprland" "kde" ];
      };
      hyprland = {
        default = [ "hyprland" "kde" ];
        "org.freedesktop.impl.portal.FileChooser" = "kde";
      };
    };
    extraPortals = with pkgs; [
      xdg-desktop-portal-hyprland
      kdePackages.xdg-desktop-portal-kde
    ];
  };
}
