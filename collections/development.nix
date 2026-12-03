{
  config,
  pkgs,
  lib,
  ...
}:

{
  imports = [
    ./../modules/neovim
    ./../modules/yazi
    ./../modules/zed
    ./../modules/notes
    ./../modules/git
    ./../modules/zellij.nix
    ./../modules/starship.nix
    ./../modules/agentic
    ./../modules/qutebrowser
    ./../modules/virtualisation.nix
    ./../modules/tmux.nix
    ./../modules/news.nix
    ./../modules/matrix.nix
  ];

  config = lib.mkIf config.cfg.development.enable {
    # System-wide dev tools
    environment.systemPackages =
      with pkgs;
      [
        # General
        git
        git-lfs # git large file storage
        fd # find rewritten in rust
        fzf
        ripgrep
        pdfgrep # search in multiple pdfs
        eza
        gnumake
        age # encryption
        just # like makefile but better
        rsync
        bash # mainly for scripting
        croc # send files to another computer
        yq # yaml parser for the console
        jq # json parser for the console
        ouch # universal archiver (zip, rar, ...)
        libqalculate # calculator CLI

        # Terminal Emulators
        kitty

        # TUIs
        git-today # recap your daily git work (via overlay)

        timr-tui
        zellij # like tmux, but written in rust...
        sshs # ssh viewer

        # Editors and Co
        meld # diff viewer

        # Languages, most of these tools are in project flakes
        deno
        nixfmt # nix language formatter
        jdk25_headless # Java

        # Networking & Security
        whosthere # discover local devices
        tigervnc # VNC and RDP

      ]
      ++ lib.optionals config.cfg.development.git.guis.gitte.enable [ gitte ]
      ++ lib.optionals config.cfg.development.git.guis.smartgit.enable [ smartgit ]
      ++ lib.optionals config.cfg.development.zed.enable [ zed-editor ]
      ++ lib.optionals config.cfg.development.freecad.enable [ freecad ]
      ++ lib.optionals config.cfg.development.languages.latex.enable [
        config.cfg.development.languages.latex.package
      ]
      ++ lib.optionals config.cfg.development.android.enable [
        android-tools # adb
        fdroidcl # install fdroid apps from your PC to your smartphone
      ]
      ++ lib.optionals config.cfg.development.languages.typst.enable [
        typst # sooo much better than LaTeX
        # typesetter # minimal typst editor (need build, takes forever)
      ]
      ++ lib.optionals config.cfg.development.languages.rust.enable [
        rustup
        glibc
        gcc
        clang
      ]
      ++ lib.optionals config.cfg.development.languages.ccpp.enable [
        glibc
        gcc
        clang
      ]
      ++ lib.optionals config.cfg.development.languages.markdown.enable [
        glow # render markdown in the console
      ]
      ++ lib.optionals config.cfg.development.languages.python.enable [
        python3
        uv # because python sucks without
      ]
      ++ lib.optionals config.cfg.development.embedded.platformio.enable [ platformio-core ];

    services.udev.packages = lib.optionals config.cfg.development.embedded.platformio.enable [
      pkgs.platformio-core.udev
    ];

    # Specific Program Modules (enable deeper integration)
    programs.direnv = {
      enable = true;
      nix-direnv.enable = true; # Critical for Nix-based development
      settings = {
        load_dotenv = true;

      };
    };

    # Visual Studio Code
    programs.vscode = lib.mkIf config.cfg.development.vscode.enable {
      enable = true;
      extensions = with pkgs.vscode-extensions; [
        dracula-theme.theme-dracula
        vscodevim.vim
        yzhang.markdown-all-in-one
        shd101wyy.markdown-preview-enhanced
        myriad-dreamin.tinymist # Typst Language Server
        jnoortheen.nix-ide
        rust-lang.rust-analyzer
      ];
    };

    ##################
    ## HOME MANAGER ##
    ##################
    home-manager.users.benjamin = {

      # LazyGit
      programs.lazygit = lib.mkIf config.cfg.development.git.tuis.lazygit.enable {
        enable = true;
        enableZshIntegration = true;
        settings = {
          customCommands = [
            {
              key = "<delete>";
              context = "files";
              command = "git update-index --assume-unchanged {{ .SelectedFile.Name }}";
            }
            {
              key = "Q";
              context = "global";
              command = "exit";
            }
            {
              key = "M";
              context = "files";
              command = "git mergetool {{ .SelectedFile.Name }}";
              loadingText = "opening mergetool";
              output = "terminal";
            }
            {
              key = "O";
              context = "global";
              command = "nemo .";
            }
            {
              key = "<c-p>";
              context = "global";
              command = "git pushall";
            }
          ];
        };
      };

      # Television (fuzzy finder)
      programs.television = {
        enable = true;
        settings = {
          tick_rate = 50;
          default_channel = "files";
        };
        channels = {
          dotenv = {
            metadata = {
              name = "dotenv";
              description = "A channel to select from .env files";
              requirements = [ "fd" ];
            };
            source = {
              command = "fd -H --type f .env";
            };
          };
          audiovideo = {
            metadata = {
              name = "audio-video";
              description = "A channel to select from audio and video files";
              requirements = [ "fd" ];
            };
            source = {
              command = "fd --extension mp4 --extension mp3 --extension webm --extension mov --extension mkv --extension flac --extension m4a --extension m4v --extension m3u";
            };
          };
        };
      };
    };
  };

}
