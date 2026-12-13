{
  config,
  pkgs,
  lib,
  activeUsers,
  ...
}:
let
  # Turns the sops-encrypted TOML list into Firefox's bookmarks.html and
  # qutebrowser's urls file (format: ./bookmarks.jq). Runs at login, so the
  # decrypted content never reaches the Nix store.
  browser-bookmarks = pkgs.writeShellApplication {
    name = "browser-bookmarks";
    runtimeInputs = with pkgs; [
      yq-go
      jq
      coreutils
    ];
    text = ''
      src="$1"
      firefox_out="$2"
      qutebrowser_out="$3"

      umask 077
      mkdir -p "$(dirname "$firefox_out")" "$(dirname "$qutebrowser_out")"
      tmp_firefox="$(mktemp "$firefox_out.XXXXXX")"
      tmp_qutebrowser="$(mktemp "$qutebrowser_out.XXXXXX")"
      trap 'rm -f "$tmp_firefox" "$tmp_qutebrowser"' EXIT

      # Invalid TOML or a malformed entry aborts before the old files are touched
      tree="$(yq -p toml -o json . "$src")"
      jq -r --arg format firefox -f ${./bookmarks.jq} <<<"$tree" > "$tmp_firefox"
      jq -r --arg format qutebrowser -f ${./bookmarks.jq} <<<"$tree" > "$tmp_qutebrowser"

      mv "$tmp_firefox" "$firefox_out"
      mv "$tmp_qutebrowser" "$qutebrowser_out"
    '';
  };

  firefoxEnabled = config.cfg.browser.firefox.enable;
  qutebrowserEnabled = config.cfg.browser.qutebrowser.enable;
in
{
  config = lib.mkIf (firefoxEnabled || qutebrowserEnabled) {
    home-manager.users.benjamin =
      { config, ... }:
      let
        firefoxFile = "${config.xdg.stateHome}/browser-bookmarks/firefox.html";
        qutebrowserFile = "${config.xdg.configHome}/qutebrowser/bookmarks/urls";
      in
      lib.mkIf (lib.elem "benjamin" activeUsers) {
        sops.secrets.browser_bookmarks = {
          sopsFile = ../../secrets/browser_bookmarks.toml;
          format = "binary";
        };

        systemd.user.services.browser-bookmarks = {
          Unit = {
            Description = "Generate browser bookmarks from the sops-encrypted list";
            After = [ "sops-nix.service" ];
          };
          Service = {
            Type = "oneshot";
            ExecStart = lib.escapeShellArgs [
              (lib.getExe browser-bookmarks)
              config.sops.secrets.browser_bookmarks.path
              firefoxFile
              qutebrowserFile
            ];
          };
          # sops-nix restarts on every activation, so this regenerates after each edit
          Install.WantedBy = [
            "default.target"
            "sops-nix.service"
          ];
        };

        # Firefox replaces all bookmarks with this file on every start
        programs.firefox.profiles.default.settings = lib.mkIf firefoxEnabled {
          "browser.places.importBookmarksHTML" = true;
          "browser.bookmarks.file" = firefoxFile;
        };
      };
  };
}
