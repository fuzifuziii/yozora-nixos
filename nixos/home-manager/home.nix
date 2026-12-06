{
  imports = [
    ./modules
    #./home-packages.nix
  ];

  home = {
    username = "fuzifuziii";
    homeDirectory = "/home/fuzifuziii";
    stateVersion = "26.11";

    sessionVariables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
      TERMINAL = "alacritty";
    };

  };
}
