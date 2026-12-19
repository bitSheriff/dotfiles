{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./scripts # notes/todo/journal/memo scripts
    ./obsidian.nix # obsidian stuff
  ];
  config = lib.mkIf config.cfg.office.enable {

    programs.zsh.interactiveShellInit = ''
      export NOTES_DIR="$HOME/notes"

      export INBOX_DIR="$NOTES_DIR/Inbox"
      export INBOX_FILE="$INBOX_DIR/Inbox.md"
      export WATCHLATER_FILE="$INBOX_DIR/Save 4 Later.md"

      export JOURNAL_DAILY_PATH="$NOTES_DIR/Journal/Daily"
      export JOURNAL_WEEKLY_PATH="$NOTES_DIR/Journal/Weekly"
    '';

    environment.systemPackages =
      with pkgs;
      [
        gum # for cli inputs
        fd # find files
        fzf # to select files
      ]
      ++ lib.optionals config.cfg.notes.obsidian.enable [ obsidian ]; # the best note system

    programs.zsh.shellAliases = {
      # Journal
      weekly = "jour --weekly";
      daily = "jour";
      yesterday = "jour -o -1";
      tomorrow = "jour -o 1";
      t = "todo";
      tl = "todo-list";
      tlt = "todo-list --tui";

      # Tasks
      watchlater = "todo -f $WATCHLATER_FILE";
      inbox = "todo -f $INBOX_FILE";
    };

    systemd.user.services.note-backup = {
      description = "Backup notes daily with git";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.getExe (
          pkgs.writeShellApplication {
            name = "note-backup";
            runtimeInputs = with pkgs; [
              git
              openssh
              hostname
            ];
            text = ''
              NOTES_DIR="''${NOTES_DIR:-$HOME/notes}"
              if [ ! -d "$NOTES_DIR" ]; then
                echo "Notes directory $NOTES_DIR does not exist."
                exit 0
              fi

              cd "$NOTES_DIR"

              if [ ! -d .git ]; then
                echo "Initializing git repository in $NOTES_DIR"
                git init
              fi

              # Local identity so commits never fail on a fresh repo
              if ! git config user.name >/dev/null 2>&1; then
                git config --local user.name "Note Backup Service"
              fi
              if ! git config user.email >/dev/null 2>&1; then
                git config --local user.email "note-backup@localhost"
              fi

              git add -A
              if ! git diff --cached --quiet; then
                git commit --no-gpg-sign -m "$(date '+%Y-%m-%d %H:%M')"
              fi

              if ! git remote get-url backup >/dev/null 2>&1; then
                git remote add backup ssh://git@10.0.0.151:2222/bitSheriff/notes.git
              fi

              # One branch per host, so hosts never overwrite each other
              branch="$(hostname)"
              git checkout -B "$branch"
              git push -u origin "$branch"
              # NAS is only reachable at home; don't fail the run elsewhere
              git push backup "$branch" || echo "Backup remote not reachable, skipped."
            '';
          }
        );
      };
    };

    systemd.user.timers.note-backup = {
      description = "Timer for daily note backup";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "daily";
        Persistent = true;
      };
    };
  };
}
