{ pkgs, config, ... }:
{
  home.pointerCursor = {
    enable = true;
    gtk.enable = true;
    package = pkgs.adwaita-icon-theme;
    name = "Adwaita";
    size = 20;
  };

  dconf.settings = {
    "org/gnome/desktop/wm/preferences" = {
      button-layout = ":";
    };
  };

  home.sessionPath = [
    "${config.home.homeDirectory}/.local/share/fuzi/bin"
  ];
  home.sessionVariables.FUZI_PATH = "${config.home.homeDirectory}/.local/share/fuzi";
}
