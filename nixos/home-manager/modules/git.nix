{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "fuzifuziii";
        email = "fuzifuziii@proton.me";
      };
    };
  };
  programs.gh = {
    enable = true;
    gitCredentialHelper = {
      enable = true;
    };
  };
}
