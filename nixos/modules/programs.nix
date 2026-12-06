{ pkgs, inputs, ... }:
{
  services.udisks2.enable = true;
  programs = {
    neovim.enable = true;
    firefox.enable = true;

    steam = {
      enable = true;
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = true;
    };

    throne = {
      enable = true;
      tunMode.enable = true;
    };

    obs-studio = {
      enable = true;
      package = (pkgs.obs-studio.override { 
        cudaSupport = true; 
      });
      plugins = with pkgs.obs-studio-plugins; [ 
        obs-pipewire-audio-capture 
      ];
    };
  };

  environment.systemPackages = with pkgs; [
    kdePackages.dolphin
    imv
    mpv

    # Apps
    aseprite
    telegram-desktop
    (prismlauncher.override {
    jdks = [ zulu21 zulu25 ];
    })
    qbittorrent
    opencode

    wordcraft
    deckcraft
    gridcraft

    (yandex-music.overrideAttrs (old: {
      postFixup = (old.postFixup or "") + ''
        install -Dm644 ${inputs.pulsesync-mod} $out/share/yandex-music/app.asar
      '';
    }))

    # Archive
    kdePackages.ark
    zip
    unzip
    rar
    unrar
    p7zip
    gcc
  ];

  fonts.packages = with pkgs; [
    corefonts
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
    nerd-fonts.jetbrains-mono
  ];

  # Remove
  environment.defaultPackages = [ ];
  programs = {
    nano.enable = false;
  };
}
