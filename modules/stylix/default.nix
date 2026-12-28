# System-wide theming (Stylix). Always on - see cfg.nix `cfg.stylix.theme`
# for the single knob exposed to hosts. Curated themes live in ./themes;
# this file only holds the shared, theme-independent defaults and the
# dispatch from `cfg.stylix.theme` to the selected theme's data.
{
  config,
  pkgs,
  lib,
  ...
}:

let
  themes = {
    catppuccin-mocha = import ./themes/catppuccin-mocha.nix { inherit pkgs; };
    dracula = import ./themes/dracula.nix { inherit pkgs; };
    gruvbox-dark = import ./themes/gruvbox-dark.nix { inherit pkgs; };
    nord = import ./themes/nord.nix { inherit pkgs; };
    booberry = import ./themes/booberry.nix { inherit pkgs; };
    kanagawa = import ./themes/kanagawa.nix { inherit pkgs; };
  };

  selected = themes.${config.cfg.stylix.theme};
in
{

  stylix = {

    enable = true;
    autoEnable = true;
    # Tracking nixpkgs-unstable means release numbers drift ahead of what
    # Stylix's version check expects, even though inputs stay in sync.
    enableReleaseChecks = false;
    base16Scheme = selected.base16Scheme;
    polarity = selected.polarity;
    image = selected.image;

    fonts = {
      serif = {
        package = pkgs.comic-neue;
        name = "Comic Neue";
      };
      sansSerif = {
        package = pkgs.comic-neue;
        name = "Comic Neue";
      };
      monospace = {
        package = pkgs.comic-mono;
        name = "Comic Mono";
      };
      emoji = {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };
    };

    # Per-host base size (cfg.stylix.fontsize, see cfg.nix) - not every host has the same screen/DPI.
    fonts.sizes.applications = config.cfg.stylix.fontsize;

    cursor = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Classic";
      size = 24;
    };

    opacity = {
      terminal = 1.0;
      applications = 1.0;
      desktop = 1.0;
      popups = 1.0;
    };

    icons = {
      enable = true;
      package = pkgs.papirus-icon-theme;
      dark = "Papirus-Dark";
      light = "Papirus-Light";
    };

    # Stylix's nvf target still writes nvf's deprecated vim.theme.{name,transparent}
    # options; disable it and wire Stylix's base16 palette into vim.theme.{themes,default}
    # directly below.
    targets.nvf.enable = false;
  };

  programs.nvf.settings.vim.theme = lib.mkIf config.programs.nvf.enable {
    enable = true;
    default = "mini-base16";
    themes.mini-base16 = {
      enable = true;
      setupOpts = {
        inherit (config.lib.stylix.colors.withHashtag)
          base00
          base01
          base02
          base03
          base04
          base05
          base06
          base07
          base08
          base09
          base0A
          base0B
          base0C
          base0D
          base0E
          base0F
          ;
      };
    };
  };

  # Home-manager-level target overrides
  home-manager.sharedModules = [
    (
      { osConfig, ... }:
      {

        stylix.targets = {
          kde.enable = true;
          gnome.enable = true;
          gtk.enable = true;
          qutebrowser.enable = false;
          hyprland.hyprpaper.enable = false;
          hyprpaper.enable = false;
          noctalia.enable = true;
          rofi.enable = false;
          starship.enable = false; # use own starship config
        };

      }
    )
  ];
}
