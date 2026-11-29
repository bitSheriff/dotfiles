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
in
{
  imports = [
  ];

  environment.systemPackages = with pkgs; [
    st_resolve
  ];

  services.syncthing = {
    enable = true;
    user = "benjamin";
    dataDir = "/home/benjamin/.config/syncthing";
    configDir = "/home/benjamin/.config/syncthing";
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
