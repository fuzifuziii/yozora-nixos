{ 
  programs = {
    home-manager.enable = true;
    nixcord = {
      enable = true;
      discord = {
        phoenix.enable = true;
        krisp.enable = true;
        silenceNoModClientWarning = true;
        vencord.enable = false;
        openASAR.enable = false;
      };
    };
  };
}
