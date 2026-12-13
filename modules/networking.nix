{
  config,
  pkgs,
  lib,
  ...
}:
let
  # List of unique IDs for your networks.
  # These are the only things visible in your Nix config.
  # You can use hashes or generic names like "wifi_1".
  wifi_ids = [
    "home"
    "hotspot"
    "wifi_1"
    "wifi_2"
    "wifi_3"
  ];
in
{

  environment.systemPackages = with pkgs; [
    ethtool
    linux-wifi-hotspot # create wifi hotspots
    speedtest-cli # download speed meter
  ];

  # Networking
  networking.networkmanager = {
    enable = true;
    # Random MAC per Wi-Fi network, stable within it so logins and DHCP leases
    # keep working. Ethernet keeps the real MAC for router DHCP reservations.
    wifi.macAddress = "stable";
    # Don't hand the hostname to every network's DHCP server
    settings.connection = {
      "ipv4.dhcp-send-hostname" = false;
      "ipv6.dhcp-send-hostname" = false;
    };
  };
  networking.firewall = {
    allowedTCPPorts = [
      22
    ];
    allowedUDPPortRanges = [
      {
        from = 7400;
        to = 7500;
      } # Common ROS 2 ports
      {
        from = 24650;
        to = 24670;
      } # Specific range for Domain 69
    ];
  };

  services.nginx = {
    enable = true;
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    # Discover others (printers etc.) but never announce this host on the LAN.
    # Moonlight then needs the Sunshine host added once by IP.
    settings.publish."disable-publishing" = true;
  };

  sops.secrets = lib.listToAttrs (
    lib.concatMap (id: [
      {
        name = "${id}_ssid";
        value = {
          sopsFile = ../secrets/wifi_credentials.yaml;
        };
      }
      {
        name = "${id}_psk";
        value = {
          sopsFile = ../secrets/wifi_credentials.yaml;
        };
      }
    ]) wifi_ids
  );

  sops.templates = lib.listToAttrs (
    map (id: {
      name = "${id}.nmconnection";
      value = {
        path = "/etc/NetworkManager/system-connections/${id}.nmconnection";
        mode = "0600";
        owner = "root";
        group = "root";
        restartUnits = [ "NetworkManager.service" ];
        content = ''
          [connection]
          id=${config.sops.placeholder."${id}_ssid"}
          type=wifi
          autoconnect=true

          [wifi]
          mode=infrastructure
          ssid=${config.sops.placeholder."${id}_ssid"}

          [wifi-security]
          key-mgmt=wpa-psk
          psk=${config.sops.placeholder."${id}_psk"}

          [ipv4]
          method=auto

          [ipv6]
          addr-gen-mode=stable-privacy
          method=auto
        '';
      };
    }) wifi_ids
  );
}
