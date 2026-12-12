{ pkgs, ... }:
{
  qt.enable = true;

  environment.systemPackages = with pkgs; [
  (symlinkJoin {
    name = "systemsettings-wrapped";
    paths = [ kdePackages.systemsettings ];
    buildInputs = [ makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/systemsettings \
        --prefix QML2_IMPORT_PATH : "${lib.makeSearchPath "lib/qt-6/qml" (with kdePackages; [
          knewstuff
          plasma-workspace
          qqc2-desktop-style
          kirigami
          kcmutils
          breeze
        ])}" \
        --prefix QT_PLUGIN_PATH : "${lib.makeSearchPath "lib/qt-6/plugins" (with kdePackages; [
          plasma-workspace
          breeze
          frameworkintegration
        ])}"
    '';
  })

    # Qt integration
    kdePackages.plasma-integration
    kdePackages.plasma-integration.qt5
    kdePackages.breeze
    kdePackages.breeze.qt5

    # Base
    quickshell
    hyprpicker
    hyprland-preview-share-picker
    quickshell

    # Screenshots
    jq
    wayfreeze
    slurp
    grim
    wl-clipboard
    cliphist

    # Other
    kdePackages.kio-admin
    pulseaudio
    inotify-tools
    libnotify
    xdg-terminal-exec
    gum
    gtk3
    cava
  ];

  programs = {
    hyprland.enable = true;
  };
}
