{
  config,
  pkgs,
  lib,
  activeUsers,
  ...
}:

{
  config = lib.mkIf config.cfg.desktop.hyprland.enable {
    home-manager.users.benjamin = lib.mkIf (lib.elem "benjamin" activeUsers) {
      services.kdeconnect.enable = true;
    };
  };
}
