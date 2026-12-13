{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./keymaps.nix
  ];
  config = lib.mkIf config.cfg.development.enable {

    environment.systemPackages = with pkgs; [
      glow # view markdown
      rsync
    ];

    programs.yazi = {
      enable = true;
      plugins = {
        inherit (pkgs.yaziPlugins) mount;
        inherit (pkgs.yaziPlugins) smart-enter;
        inherit (pkgs.yaziPlugins) git;
        inherit (pkgs.yaziPlugins) piper;
        inherit (pkgs.yaziPlugins) lazygit;
        inherit (pkgs.yaziPlugins) rsync;
        inherit (pkgs.yaziPlugins) ouch; # for archives
        inherit (pkgs.yaziPlugins) mediainfo;
      };
      settings = {
        yazi = {
          mgr = {
            ratio = [
              1
              4
              3
            ];
            sort_by = "alphabetical";
            sort_sensitive = false;
            sort_reverse = false;
            sort_dir_first = true;
            linemode = "none";
            show_hidden = true;
            show_symlink = true;
            scrolloff = 5;
          };

          preview = {
            tab_size = 2;
            max_width = 600;
            max_height = 900;
            cache_dir = "";
          };

          opener = {
            edit = [
              {
                run = "nvim %s";
                desc = "neovim";
                block = true;
                for = "unix";
              }
              {
                run = "zed %s";
                desc = "zed";
                block = false;
                for = "unix";
              }
              {
                run = "zed -n %s";
                desc = "zed (new workspace)";
                block = false;
                for = "unix";
              }
            ];
            open = [
              {
                run = "xdg-open %s";
                desc = "Open";
                for = "linux";
              }
              {
                run = "open %s";
                desc = "Open";
                for = "macos";
              }
            ];
            reveal = [
              {
                run = "xdg-open %d1";
                desc = "Reveal";
                for = "linux";
              }
              {
                run = ''exiftool "%s1"; echo "Press enter to exit"; read _'';
                block = true;
                desc = "Show EXIF";
                for = "unix";
              }
            ];
            extract = [
              {
                run = "ouch d -y %s"; # -y is for yes
                desc = "(ouch) Extract here";
                block = true; # wait for completion so no task is left
                for = "unix";
              }
              {
                run = ''file-roller "%s1"'';
                desc = "Open with File-Roller";
                orphan = true;
                for = "unix";
              }
              {
                run = ''unrar x "%s1"'';
                desc = "(unrar) Extract here";
                block = true;
                for = "unix";
              }
              {
                run = ''unzip "%s1"'';
                desc = "(unzip) Extract here";
                block = true;
                for = "unix";
              }
            ];
            play = [
              {
                run = "mpv %s";
                orphan = true;
                for = "unix";
              }
              {
                run = ''mediainfo "%s1"; echo "Press enter to exit"; read _'';
                block = true;
                desc = "Show media info";
                for = "unix";
              }
            ];
            viewPDF = [
              {
                run = "zathura %s";
                orphan = true;
                for = "unix";
              }
              {
                run = "okular %s";
                orphan = true;
                for = "unix";
              }
            ];
            viewImage = [
              {
                run = "qview %s";
                orphan = true;
                for = "unix";
              }
            ];
            viewEpub = [
              {
                run = "foliate %s";
                orphan = true;
                for = "unix";
                desc = "Open with Foliate";
              }
              {
                run = "okular %s";
                orphan = true;
                for = "unix";
                desc = "Open with Okular";
              }
            ];
            openMarkdown = [
              {
                run = "nvim %s";
                desc = "neovim";
                block = true;
                for = "unix";
              }
              {
                run = "zed %s";
                desc = "Zed";
                block = false;
                for = "unix";
              }
              {
                run = "marktext %s";
                desc = "Marktext";
                block = false;
                for = "unix";
              }
            ];
            openMusic = [
              {
                run = "kew play %s";
                desc = "Open with Kew";
                block = true;
                for = "unix";
              }
              {
                run = "picard %s";
                desc = "Open with MuiscBrainz Picard";
                block = false;
                for = "unix";
              }
            ];
            openVideo = [
              {
                run = "mpv %s";
                orphan = true;
                for = "unix";
                block = false;
              }
              {
                run = "haruna %s";
                orphan = true;
                for = "unix";
                block = false;
              }
            ];
            openDiffMerger = [
              {
                run = "meld %s";
                desc = "Open with Meld";
                block = false;
              }
            ];
          };
          open = {
            rules = [
              {
                mime = "application/epub+zip";
                use = [
                  "viewEpub"
                  "reveal"
                ];
              }
              {
                # comic books are just renamed rar/zip archives, so they can only
                # be told apart by name; must come before the archive rules
                url = "*.{cbr,cbz,CBR,CBZ}";
                use = [
                  "viewPDF"
                  "extract"
                  "reveal"
                ];
              }
              {
                mime = "text/plain";
                use = [
                  "openMarkdown"
                  "openDiffMerger"
                ];
              }
              {
                mime = "text/*";
                use = [
                  "edit"
                  "reveal"
                  "openMarkdown"
                  "openDiffMerger"
                ];
              }
              {
                mime = "image/*";
                use = [
                  "viewImage"
                  "open"
                  "reveal"
                ];
              }
              {
                mime = "audio/*";
                use = [
                  "openMusic"
                  "reveal"
                ];
              }
              {
                mime = "video/*";
                use = [
                  "openVideo"
                  "reveal"
                ];
              }
              {
                mime = "inode/x-empty";
                use = [
                  "edit"
                  "reveal"
                ];
              }
              {
                mime = "application/{zip,rar,7z*,tar,gzip,xz,zstd,bzip*,lzma,compress,archive,cpio,arj,xar,ms-cab*}";
                use = [
                  "extract"
                  "reveal"
                ];
              }
              {
                mime = "application/*pdf";
                use = [
                  "viewPDF"
                  "reveal"
                ];
              }
              {
                mime = "application/json";
                use = [
                  "edit"
                  "reveal"
                ];
              }
              {
                mime = "*/javascript";
                use = [
                  "edit"
                  "reveal"
                ];
              }
              {
                mime = "*";
                use = [
                  "open"
                  "reveal"
                ];
              }
            ];
          };
        };

      };
    };

  };
}
