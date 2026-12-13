{
  config,
  lib,
  activeUsers,
  ...
}:

{
  config = lib.mkIf config.cfg.office.enable {
    home-manager.users.benjamin = lib.mkIf (lib.elem "benjamin" activeUsers) (
      { config, pkgs, ... }:
      let
        credentialFile = "${config.xdg.configHome}/vdirsyncer/nextcloud-app-password";

        configureNextcloudCalDAV = pkgs.writeShellApplication {
          name = "nextcloud-caldav-auth";
          runtimeInputs = [
            pkgs.coreutils
            pkgs.vdirsyncer
          ];
          text = ''
            printf 'Nextcloud app password: ' >&2
            IFS= read -r -s app_password
            printf '\n' >&2

            if [ -z "$app_password" ]; then
              echo 'No app password entered.' >&2
              exit 1
            fi

            install -d -m 0700 "$(dirname ${lib.escapeShellArg credentialFile})"
            umask 077
            printf '%s' "$app_password" > ${lib.escapeShellArg credentialFile}
            unset app_password

            vdirsyncer discover calendar_nextcloud
            vdirsyncer metasync calendar_nextcloud
            vdirsyncer sync calendar_nextcloud
          '';
        };
      in
      {
        accounts.calendar = {
          basePath = "${config.xdg.dataHome}/calendars";
          accounts.nextcloud = {
            primary = true;

            local.path = "${config.xdg.dataHome}/calendars/nextcloud";

            remote = {
              type = "caldav";
              url = "https://cloud.mandl-meyer.me/remote.php/dav/calendars/benjamin/";
              userName = "benjamin";
              passwordCommand = [
                "${pkgs.coreutils}/bin/cat"
                credentialFile
              ];
            };

            vdirsyncer = {
              enable = true;
              itemTypes = [
                "VEVENT"
                "VTODO"
              ];
              metadata = [
                "color"
                "displayname"
              ];
            };

            khal = {
              enable = true;
              type = "discover";
              glob = "*";
            };
          };
        };

        programs = {
          vdirsyncer.enable = true;

          khal = {
            enable = true;
            locale = {
              default_timezone = "Europe/Vienna";
              local_timezone = "Europe/Vienna";
              firstweekday = 0;
              weeknumbers = "left";
              dateformat = "%d.%m.%Y";
              longdateformat = "%d.%m.%Y";
              timeformat = "%H:%M";
              datetimeformat = "%d.%m.%Y %H:%M";
              longdatetimeformat = "%d.%m.%Y %H:%M";
            };
          };

          todoman = {
            enable = true;
            glob = "nextcloud/*";
            extraConfig = ''
              date_format = "%d.%m.%Y"
              time_format = "%H:%M"
            '';
          };
        };

        services.vdirsyncer = {
          enable = true;
          frequency = "*:0/10";
        };

        home.packages = [ configureNextcloudCalDAV ];
      }
    );
  };
}
