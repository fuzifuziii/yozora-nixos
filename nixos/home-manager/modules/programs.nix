{
  programs = {
    home-manager.enable = true;
    # Apps
    nixcord = {
      enable = true;
      discord = {
        krisp.enable = true;
        silenceNoModClientWarning = true;
      };
    };
  };
}
