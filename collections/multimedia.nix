{
  config,
  pkgs,
  lib,
  activeUsers,
  ...
}:
let
  digest-mp3s =
    pkgs.writers.writePython3Bin "digest-mp3s"
      {
        flakeIgnore = [
          "E501"
          "E302"
          "E226"
          "E305"
        ];
      }
      ''
        import os
        import sys
        import json
        import subprocess
        import shutil
        import re
        from pathlib import Path

        # Nix will inject the absolute paths to these binaries in the store!
        FFPROBE = "${pkgs.ffmpeg}/bin/ffprobe"
        TREE = "${pkgs.tree}/bin/tree"

        def sanitize_name(name):
            if not name:
                return "Unknown"
            safe = re.sub(r'[\\/*?:"<>|]', '_', name)
            return safe.strip() or "Unknown"

        def get_metadata(filepath):
            cmd = [
                FFPROBE, "-v", "quiet", "-print_format", "json",
                "-show_format", str(filepath)
            ]
            try:
                result = subprocess.run(cmd, capture_output=True, text=True, check=True)
                data = json.loads(result.stdout)
                tags = data.get("format", {}).get("tags", {})
                return {k.lower(): v for k, v in tags.items()}
            except (subprocess.CalledProcessError, json.JSONDecodeError):
                return {}

        def digest_mp3s(source_dir, dest_dir):
            source_path = Path(source_dir)
            dest_path = Path(dest_dir)

            mp3_files = list(source_path.rglob("*.mp3"))

            if not mp3_files:
                print(f"No MP3 files found in {source_dir}")
                return

            print(f"Found {len(mp3_files)} MP3 files. Digesting...\n")

            for filepath in mp3_files:
                tags = get_metadata(filepath)

                artist_raw = tags.get("album_artist") or tags.get("album artist")
                if not artist_raw:
                    artist_raw = tags.get("artist", "Unknown Artist")

                artist = re.split(r'[/;]', artist_raw)[0].strip()
                album = tags.get("album", "Unknown Album")

                safe_artist = sanitize_name(artist)
                safe_album = sanitize_name(album)

                target_dir = dest_path / safe_artist / safe_album
                target_dir.mkdir(parents=True, exist_ok=True)

                target_file = target_dir / filepath.name

                if not target_file.exists():
                    print(f"Moving: '{filepath.name}' -> {safe_artist}/{safe_album}/")
                    shutil.move(str(filepath), str(target_file))
                else:
                    print(f"Skipping: '{filepath.name}' (already exists in destination)")

            print("\n" + "="*40)
            print("Digestion Complete! Here is your library:")
            print("="*40)

            subprocess.run([TREE, "-d", "-L", "2", str(dest_path)])

        if __name__ == "__main__":
            if len(sys.argv) != 3:
                print("Usage: digest-mp3s <source_directory> <destination_directory>")
                sys.exit(1)

            src = sys.argv[1]
            dst = sys.argv[2]

            if not os.path.isdir(src):
                print(f"Error: Source directory '{src}' does not exist.")
                sys.exit(1)

            digest_mp3s(src, dst)
      '';
in

{

  imports = [
    ../modules/mpv
    ../modules/mpd.nix
    ../modules/kew.nix
    ../modules/kodi.nix
    ../modules/koreader
  ];

  config = lib.mkIf config.cfg.multimedia.enable {
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

    environment.systemPackages =
      with pkgs;
      [
        pipewire.jack # provides pw-jack wrapper for jack apps instead of global LD_LIBRARY_PATH
        exiftool # read and write metadata

        # Image & Graphics
        # gimp # like photoshop but without selling your soul
        # inkscape
        ente-desktop # encrypted photo backup
        qview # minimal image viewer
        gthumb # viewer and simple editor
        imagemagick # i think there is nothing it cannot do
        gradia # image manipulation

        # Video & Recording
        vlc

        # Audio
        pavucontrol
        spotify
        audacity # audio editor
        picard # mp3tag editor very useful for auto-detection with MusicBrainz Library
        eartag # very simple mp3tagv2 editor
        feishin # jellyfin and navidrone music player (spotify alike)
        # asunder # ripping cd's like its 2000
        id3v2 # cli-tool to work with mp3v2tags

        digest-mp3s
      ]
      ++ lib.optionals config.cfg.multimedia.ebooks.enable [
        exiftool # read and write metadata
        foliate # ebook reader
        gnome-epub-thumbnailer # render epub thumbnails
      ]
      ++ lib.optionals config.cfg.multimedia.comics.enable [
        komikku # comic reader
      ]
      ++ lib.optionals config.cfg.multimedia.newsflash.enable [
        newsflash # Gtk RSS Reader
      ]
      ++ lib.optionals config.cfg.multimedia.podcasts.kasts.enable [
        kdePackages.kasts
      ]

      # Host Specifics
      ++ lib.optionals (config.networking.hostName == "rhodos") [
        fladder
      ];

    services.tumbler.enable = true; # image thumbnails

    ##################
    ## HOME MANAGER ##
    ##################
    home-manager.users.benjamin =
      { config, ... }:
      lib.mkIf (lib.elem "benjamin" activeUsers) {
        home.packages = with pkgs; [
          # kew # terminal music player -> own module now
          musikcube # another terminal music player
          cliamp # music and radio terminal player
        ];
      };
  };
}
