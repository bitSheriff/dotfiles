{
  config,
  pkgs,
  inputs,
  lib,
  ...
}:

{

  config = lib.mkIf config.cfg.communication.meshtastic.enable {

    environment.systemPackages = with pkgs; [
      meshtastic
      contact # tui for meshtastic
    ];

  };
}
