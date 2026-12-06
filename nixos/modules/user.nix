{ pkgs, user, ... }:

{
  programs.fish.enable = true;

  users = {
    defaultUserShell = pkgs.fish;
    users.fuzifuziii = {
      isNormalUser = true;
      extraGroups = [
        "wheel"
      ];
    };
  };
}
