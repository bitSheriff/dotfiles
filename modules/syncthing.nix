{
  config,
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
in
{
  imports = [
  ];

  environment.systemPackages = with pkgs; [
    st_resolve
    st_delete
  ];

  services.syncthing = {
    enable = true;
    user = "benjamin";
    dataDir = "/home/benjamin/.config/syncthing";
    configDir = "/home/benjamin/.config/syncthing";
    # Devices/folders are managed via the GUI; the default (true) deletes them on every start.
    overrideDevices = false;
    overrideFolders = false;
    settings = {
      gui = {
        insecureSkipHostcheck = true;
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

}
