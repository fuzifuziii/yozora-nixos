{ pkgs, ...}:
{
  services.xserver.enable = true;
  services.xserver.excludePackages = [ pkgs.xterm ];

  services.displayManager.ly = {
    enable = true;
    settings = {
      session_log = "/dev/null";
    };
  };
}
