{
  config,
  pkgs,
  inputs,
  lib,
  activeUsers,
  ...
}:
{

  config = lib.mkIf config.cfg.office.enable {
    environment.systemPackages = with pkgs; [
      kooha # screen recorder
    ];

    ##################
    ## HOME MANAGER ##
    ##################
    home-manager.users.benjamin = lib.mkIf (lib.elem "benjamin" activeUsers) {
      services.flameshot = {
        enable = true;
        settings = {
          General = {
            disabledTrayIcon = false;
            showStartupLaunchMessage = false;
            contrastOpacity = 0;
          };
        };
      };
    };
  };
}
