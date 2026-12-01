# Sunshine game/screen streaming host (for Moonlight clients). Kept
# independent of cfg.gaming.enable since it's also used for office
# screensharing. collections/gaming.nix imports this file.
{ config, lib, ... }:
{
  config = lib.mkIf config.cfg.gaming.sunshine.enable {
    services.sunshine = {
      enable = true;
      autoStart = true;
      capSysAdmin = true; # KMS capture on Wayland needs CAP_SYS_ADMIN
      openFirewall = true;
    };
  };
}
