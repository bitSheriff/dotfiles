{
  config,
  pkgs,
  lib,
  activeUsers,
  ...
}:
{
  config = lib.mkIf config.cfg.homeassistant.agent.enable {
    home-manager.users.benjamin =
      { config, ... }:
      let
        secrets = config.sops.secrets;
        stateDir = "${config.xdg.configHome}/go-hass-agent";

        # Registers once with the long-lived token, then the agent only uses its webhook.
        # The token is only passed as a flag, so skip the call when already registered.
        register = pkgs.writeShellApplication {
          name = "hass-agent-register";
          runtimeInputs = [
            pkgs.go-hass-agent
            pkgs.gnugrep
          ];
          text = ''
            if grep -qsE '^\s*registered\s*=\s*true' "${stateDir}/preferences.toml"; then
              exit 0
            fi
            go-hass-agent register --no-log-file \
              --server "$(< ${secrets."homeassistant/url".path})" \
              --token "$(< ${secrets."homeassistant/agent_token".path})"
          '';
        };
      in
      lib.mkIf (lib.elem "benjamin" activeUsers) {
        sops.secrets = {
          "homeassistant/url".key = "homeassistant/url";
          "homeassistant/agent_token".key = "homeassistant/agent_token";
        };

        systemd.user.services.go-hass-agent = {
          Unit = {
            Description = "Go Hass Agent";
            After = [
              "sops-nix.service"
              "network-online.target"
            ];
            Wants = [ "sops-nix.service" ];
          };
          Service = {
            ExecStartPre = lib.getExe register;
            ExecStart = "${lib.getExe pkgs.go-hass-agent} run --no-log-file";
            Restart = "on-failure";
            RestartSec = 30;
          };
          Install.WantedBy = [ "default.target" ];
        };
      };
  };
}
