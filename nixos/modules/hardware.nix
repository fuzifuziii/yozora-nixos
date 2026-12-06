{ pkgs, config, ... }:
{
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
    };

    nvidia = {
      modesetting.enable = true;
      powerManagement.enable = true;
      open = true;
      nvidiaSettings = true;
      package = config.boot.kernelPackages.nvidiaPackages.latest;
    };

    xone.enable = true;
    bluetooth = {
      enable = true;
      powerOnBoot = false;
    };
  };

  services = {
    upower.enable = true;
    power-profiles-daemon.enable = true;
  };
}
