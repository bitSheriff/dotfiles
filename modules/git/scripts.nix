# The git helper scripts, as plain derivations.
#
# Mirrors the pattern used by ../hledger/scripts.nix: this file takes only
# `pkgs` and returns packages, keeping the scripts self-contained and
# decoupled from home-manager/NixOS module wiring, which lives in ./default.nix.
{ pkgs }:

{
  worktree-init = pkgs.writeShellScriptBin "worktree-init" ''
    url=''${1}
    dir=''${2}
    mkdir ''${dir}
    cd ''${dir}
    git clone --bare ''${url} .bare
    echo "gitdir: ./.bare" >.git
    git config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
    git fetch
    git for-each-ref --format='%(refname:short)' refs/heads | xargs -n1 -I{} git branch --set-upstream-to=origin/{}
    git worktree add main
  '';

  gp-all = pkgs.writeShellApplication {
    name = "gp-all";
    runtimeInputs = with pkgs; [
      git
      coreutils
      findutils
      openssh
    ];
    text = ''
      jobs="''${GP_ALL_JOBS:-8}"
      per_repo_timeout="''${GP_ALL_TIMEOUT:-30}"

      # Never block on credential or host-key prompts, and give up early on
      # unreachable remotes (LAN forges not present on the current network).
      export GIT_TERMINAL_PROMPT=0
      export GIT_SSH_COMMAND="''${GIT_SSH_COMMAND:-ssh} -o BatchMode=yes -o ConnectTimeout=5"

      pull_repo() {
        local repo="$1" before after status=0
        before="$(git -C "$repo" rev-parse HEAD 2>/dev/null || echo none)"
        timeout --kill-after=5s "''${per_repo_timeout}s" \
          git -C "$repo" pull --ff-only --recurse-submodules --quiet >/dev/null 2>&1 || status=$?
        after="$(git -C "$repo" rev-parse HEAD 2>/dev/null || echo none)"

        if [ "$status" -eq 124 ] || [ "$status" -eq 137 ]; then
          printf 'timeout\t%s\n' "$repo"
        elif [ "$status" -ne 0 ]; then
          printf 'failed\t%s\n' "$repo"
        elif [ "$before" != "$after" ]; then
          printf 'updated\t%s\n' "$repo"
        fi
      }

      # Worker mode: one repo per invocation, used by the xargs fan-out below.
      if [ "''${1:-}" = "--pull-one" ]; then
        pull_repo "$2"
        exit 0
      fi

      root="''${1:-''${CODE_DIR:-$HOME/code}}"

      if [ ! -d "$root" ]; then
        echo "gp-all: no such directory: $root" >&2
        exit 1
      fi
      root="''${root%/}"

      work="$(mktemp -d)"
      trap 'rm -rf "$work"' EXIT

      walk() {
        local dir="$1" child
        if [ -e "$dir/.git" ]; then
          # Bare checkouts (worktree layout) cannot be pulled; descend instead.
          if [ "$(git -C "$dir" rev-parse --is-bare-repository 2>/dev/null)" != "true" ]; then
            printf '%s\n' "$dir"
            return
          fi
        fi
        for child in "$dir"/*/; do
          [ -d "$child" ] || continue
          case "$(basename "$child")" in
            .bare | node_modules | result) continue ;;
          esac
          walk "''${child%/}"
        done
      }

      walk "$root" >"$work/repos"
      echo "gp-all: pulling $(wc -l <"$work/repos") repos under $root ($jobs parallel, ''${per_repo_timeout}s each)"

      xargs -r -a "$work/repos" -d '\n' -P "$jobs" -I{} \
        "$0" --pull-one {} >"$work/out" || true

      report() {
        local kind="$1" label="$2" state repo line
        local -a hits=()
        while IFS=$'\t' read -r state repo; do
          if [ "$state" = "$kind" ]; then
            hits+=("''${repo#"$root"/}")
          fi
        done <"$work/out"
        if [ ''${#hits[@]} -eq 0 ]; then
          return 1
        fi
        echo "$label"
        for line in "''${hits[@]}"; do
          echo "  $line"
        done
      }

      report updated "updated:" || echo "nothing updated"

      status=0
      report timeout "unreachable (timed out):" && status=1
      report failed "failed:" && status=1
      exit "$status"
    '';
  };
}
