{ config, pkgs, ... }:

{
  boot.extraModulePackages = with config.boot.kernelPackages; [
    msi-ec
  ];

  boot.kernelModules = [ "msi-ec" "ec_sys" ];
  boot.kernelParams = [ "ec_sys.write_support=1" ];

  environment.systemPackages = with pkgs; [
    mcontrolcenter
  ];

  services.dbus.packages = [ pkgs.mcontrolcenter ];
}

