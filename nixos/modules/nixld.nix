{ pkgs, ... }:
{
  programs = {
    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        stdenv.cc.cc
        openssl
        nss
        nspr
        glib
        gtk3
        at-spi2-atk
        at-spi2-core
        dbus
        cups
        expat
        libdrm
        libgbm
        mesa
        libxkbcommon
        pango
        cairo
        alsa-lib
        libGL
        libpulseaudio
        libnotify
        libsecret
        systemd
        libx11
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxrandr
        libxcb
        libxcursor
        libxi
        libxtst
        libxscrnsaver
        libxshmfence
        pipewire
      ];
    };
  };
}
