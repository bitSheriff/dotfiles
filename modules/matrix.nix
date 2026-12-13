{
  config,
  pkgs,
  inputs,
  lib,
  activeUsers,
  ...
}:
{

  config = lib.mkIf config.cfg.communication.matrix.enable {
    environment.systemPackages = with pkgs; [
      cinny-desktop # beautiful matrix chat client
    ];

    ##################
    ## HOME MANAGER ##
    ##################
    home-manager.users.benjamin = lib.mkIf (lib.elem "benjamin" activeUsers) {
      programs.iamb = {
        enable = true;
        settings = { };
      };

      sops.secrets = {
        iamb_config = {
          sopsFile = ../secrets/iamb_config.txt;
          format = "binary";
          path = "${config.users.users.benjamin.home}/.config/iamb/config.toml";
        };

      };
    };
  };
}
