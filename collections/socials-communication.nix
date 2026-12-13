{
  config,
  pkgs,
  lib,
  ...
}:
{
  imports = [
    ./../modules/irc.nix
    ./../modules/matrix.nix
    ./../modules/meshtastic.nix
    ./../modules/simplex.nix
    ./../modules/thunderbird.nix
  ];

  environment.systemPackages =
    with pkgs;
    lib.optionals config.cfg.communication.signal.enable [
      signal-desktop # chat without Mark Zuckerberg
      signal-cli
    ]
    ++ lib.optionals config.cfg.communication.mumble.enable [
      mumble # low latency voice rooms
    ]
    ++ lib.optionals config.cfg.socials.mastodon.enable [
      toot # TUI for mastodon
      # kdePackages.tokodon # KDE GUI
      tuba # Gnomes Mastodon client
    ]
    ++ lib.optionals config.cfg.communication.mail.tuta.enable [
      tutanota-desktop # secure encrypted email
    ];
}
