{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.cfg.communication.simplex;
in
{
  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ pkgs.simplex-chat-desktop ];

    # Chatting only needs outgoing connections to the relays. This port is for
    # "Link a mobile": the phone connects to the desktop over the LAN. The app
    # picks a random port unless the same one is set there (untick "random port").
    networking.firewall.allowedTCPPorts = [ cfg.linkMobilePort ];
  };
}
