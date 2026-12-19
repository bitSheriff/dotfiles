{
  config,
  lib,
  pkgs,
  activeUsers,
  ...
}:
let
  st_resolve = pkgs.writeShellApplication {
    name = "st-resolve";
    runtimeInputs = with pkgs; [
      fd
      meld
      gnused
    ];
    text = ''
      # We use fd to find conflicts and loop through them
      fd --hidden --no-ignore --exclude .git --exclude .stversions --exclude .trash ".sync-conflict-" . --type f | while read -r conflict_file; do

        # Extract the original filename
        original_file=$(printf '%s\n' "$conflict_file" | sed -E 's/\.sync-conflict-[0-9]{8}-[0-9]{6}-[A-Z0-9]+(\.[^.]+)?$/\1/')

        if [ -f "$original_file" ]; then
          echo "------------------------------------------------"
          echo "Conflict found: $conflict_file"
          # Open Meld. Script pauses here until Meld is closed.
          meld "$original_file" "$conflict_file"

          printf "Delete conflict file? [Y/n] "
          read -r confirm < /dev/tty

          if [[ ! "$confirm" =~ ^[nN]$ ]]; then
            rm "$conflict_file"
            echo "✓ Deleted."
          else
            echo "○ Kept."
          fi
        else
          echo "------------------------------------------------"
          echo "⚠ Warning: Original file not found for: $conflict_file"
        fi
      done

      echo "------------------------------------------------"
      echo "Process complete."
    '';
  };
  st_delete = pkgs.writeShellApplication {
    name = "st-delete";
    runtimeInputs = with pkgs; [ fd ];
    text = ''
      mapfile -t conflicts < <(fd --hidden --no-ignore --exclude .git --exclude .stversions --exclude .trash ".sync-conflict-" . --type f)

      if [ "''${#conflicts[@]}" -eq 0 ]; then
        echo "No conflicted files found."
        exit 0
      fi

      echo "Conflicted files found:"
      printf '%s\n' "''${conflicts[@]}"
      echo "------------------------------------------------"

      printf "Delete all %d conflicted files and keep the originals? [Y/n] " "''${#conflicts[@]}"
      read -r confirm < /dev/tty

      if [[ ! "$confirm" =~ ^[nN]$ ]]; then
        for conflict_file in "''${conflicts[@]}"; do
          rm "$conflict_file"
          echo "✓ Deleted: $conflict_file"
        done
      else
        echo "○ Nothing deleted."
      fi
    '';
  };
  hostName = config.networking.hostName;
  # Hosts with cert/key in secrets/syncthing.yaml; others generate a new identity on first start.
  hostsWithIdentity = [
    "rhodos"
    "makedon"
  ];
  hasIdentity = builtins.elem hostName hostsWithIdentity;
  identitySecret = name: {
    sopsFile = ../secrets/syncthing.yaml;
    key = "${hostName}/${name}";
  };
in
{
  config = lib.mkIf config.cfg.syncthing.enable {
    sops.secrets = lib.mkIf hasIdentity {
      "syncthing/key" = identitySecret "key";
      "syncthing/cert" = identitySecret "cert";
    };
    environment.systemPackages = with pkgs; [
      st_resolve
      st_delete
    ];

    services.syncthing = {
      enable = true;
      user = "benjamin";
      dataDir = "/home/benjamin/.config/syncthing";
      configDir = "/home/benjamin/.config/syncthing";
      key = lib.mkIf hasIdentity config.sops.secrets."syncthing/key".path;
      cert = lib.mkIf hasIdentity config.sops.secrets."syncthing/cert".path;
      # overrideDevices/overrideFolders stay true: anything not declared here is removed on start.
      settings = {
        gui = {
          insecureSkipHostcheck = true;
        };
        options = {
          urAccepted = -1; # declined: no usage reports
          crashReportingEnabled = false;
        };
        devices = {
          rhodos.id = "FSA7VP5-DNMVSJZ-M7GHF5Y-PMNUN6Z-GZ5AW4N-Z4QJ662-QGYMDA5-JEFJOQ7";
          makedon.id = "LMJFM3O-S5CWTSE-2OPPN55-E5RAFTT-Y5ATRU6-7ZWNZL6-FB6JYAI-QTU4OQE";
          nasimov.id = "GAQCB7W-J4LRXQ4-C6BZRQB-LNE64Z7-M3Z7C3P-UX6HQDV-K5A7TLR-X234YQF";
          "Pixel 10 Pro".id = "EVYNVYE-Z5AAKRA-TIIULRW-WTCDBKV-2ZLIIOJ-DECEUW2-J264G4X-ONLTNAJ";
        };
        folders = {
          # IDs must match the existing ones so peers keep treating them as the same folder.
          "j9xha-qhtga" = {
            label = "Notes";
            path = config.cfg.syncthing.folders.notes.path;
            fsWatcherDelayS = 120; # wait 2min after last edit, to avoiud live editing sync conflicts
            versioning = {
              type = "staggered";
              params = {
                cleanInterval = "3600";
                maxAge = "1209600"; # 14 days
              };
            };
            devices = [
              "rhodos"
              "makedon"
              "nasimov"
              "Pixel 10 Pro"
            ];
          };
          "ztrvs-tm5zy" = {
            label = "Wallpapers";
            path = config.cfg.syncthing.folders.wallpapers.path;
            devices = [
              "rhodos"
              "makedon"
              "nasimov"
            ];
          };
        };
      };
    };

    networking.hosts = {
      # probably this is not needed because modern browsers will resolve all *.localhost urls to localhost
      "127.0.0.1" = [ "syncthing.localhost" ];
    };

    services.nginx = {
      virtualHosts."syncthing.localhost" = {
        listen = [
          {
            addr = "127.0.0.1";
            port = 80;
          }
        ];
        locations."/" = {
          proxyPass = "http://127.0.0.1:8384";
          proxyWebsockets = true;
        };
      };
    };
  };
}
