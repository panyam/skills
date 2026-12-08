#!/usr/bin/env bash
# Install every skill in this repo into one or more agents' skill dirs.
#
#   ./install.sh                         # claude + agents (the cross-client dir)
#   ./install.sh cursor codex            # pick agents: claude agents cursor copilot codex
#   ./install.sh --all
#   ./install.sh --copy                  # copy files instead of symlinking to this clone
#   ./install.sh --copy --dest DIR       # any dir, e.g. a project's .claude/skills
#   ./install.sh --only start-pr,retriage
#   ./install.sh --uninstall [same options]
#
# Symlinks follow this clone, so a git pull updates them. Copies don't depend
# on the clone; rerun with --copy to update. A copied skill carries a
# .panyam-skills marker, and only marked dirs are replaced or removed.
# Skills call siblings through ../<skill>/, so install them side by side.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$REPO/skills"
MARKER=.panyam-skills

dest_for() {
  case "$1" in
    claude)  echo "$HOME/.claude/skills" ;;
    agents)  echo "$HOME/.agents/skills" ;;
    cursor)  echo "$HOME/.cursor/skills" ;;
    copilot) echo "$HOME/.copilot/skills" ;;
    codex)   echo "$HOME/.codex/skills" ;;
    *) echo "unknown agent: $1 (claude agents cursor copilot codex)" >&2; exit 2 ;;
  esac
}

uninstall=0
copy=0
only=""
dests=()
agents=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --uninstall) uninstall=1 ;;
    --copy) copy=1 ;;
    --all) agents=(claude agents cursor copilot codex) ;;
    --dest) dests+=("$2"); shift ;;
    --only) only=",$2,"; shift ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    -*) echo "unknown option: $1" >&2; exit 2 ;;
    *) agents+=("$1") ;;
  esac
  shift
done
if [[ ${#agents[@]} -eq 0 && ${#dests[@]} -eq 0 ]]; then agents=(claude agents); fi
for agent in ${agents[@]+"${agents[@]}"}; do dests+=("$(dest_for "$agent")"); done

for dest in "${dests[@]}"; do
  if [[ -L "$dest" ]]; then
    echo "skip $dest: it is a symlink to $(readlink "$dest"); make it a real dir first" >&2
    continue
  fi
  echo "$dest"
  mkdir -p "$dest"
  # Drop links to skills this repo no longer has.
  for link in "$dest"/*; do
    if [[ -L "$link" && ! -e "$link" && "$(readlink "$link")" == "$SRC/"* ]]; then
      rm "$link"; echo "  removed stale $(basename "$link")"
    fi
  done
  for skill in "$SRC"/*/; do
    name=$(basename "$skill")
    [[ -z "$only" || "$only" == *",$name,"* ]] || continue
    target="$dest/$name"
    ours=0
    if [[ -L "$target" && "$(readlink "$target")" == "$SRC/$name" ]]; then ours=1; fi
    if [[ -d "$target" && ! -L "$target" && -f "$target/$MARKER" ]]; then ours=1; fi

    if [[ $uninstall == 1 ]]; then
      if [[ $ours == 1 ]]; then rm -rf "$target"; echo "  removed $name"; fi
      continue
    fi
    if [[ -e "$target" && $ours == 0 && ! -L "$target" ]]; then
      echo "  skip $name: $target exists and was not installed from here" >&2
      continue
    fi
    rm -rf "$target"
    if [[ $copy == 1 ]]; then
      cp -R "${skill%/}" "$target"
      echo "installed from $REPO" > "$target/$MARKER"
      echo "  $name (copied)"
    else
      ln -s "$SRC/$name" "$target"
      echo "  $name"
    fi
  done
done
