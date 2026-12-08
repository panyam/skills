#!/usr/bin/env bash
# Symlink every skill in this repo into one or more agents' user skill dirs.
#
#   ./install.sh                  # claude + agents (the cross-client dir)
#   ./install.sh cursor codex     # pick agents
#   ./install.sh --all
#   ./install.sh --uninstall [agents...]
#
# Each skill gets its own link, so these dirs can also hold skills from
# elsewhere. Skills call siblings through ../<skill>/, so install all of them.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$REPO/skills"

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
agents=()
for a in "$@"; do
  case "$a" in
    --uninstall) uninstall=1 ;;
    --all) agents=(claude agents cursor copilot codex) ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) agents+=("$a") ;;
  esac
done
[[ ${#agents[@]} -gt 0 ]] || agents=(claude agents)

for agent in "${agents[@]}"; do
  dest=$(dest_for "$agent")
  if [[ -L "$dest" ]]; then
    echo "skip $agent: $dest is a symlink to $(readlink "$dest"); make it a real dir first" >&2
    continue
  fi
  echo "$agent -> $dest"
  mkdir -p "$dest"
  # Drop links to skills this repo no longer has.
  for link in "$dest"/*; do
    if [[ -L "$link" && ! -e "$link" && "$(readlink "$link")" == "$SRC/"* ]]; then
      rm "$link"; echo "  removed stale $(basename "$link")"
    fi
  done
  for skill in "$SRC"/*/; do
    name=$(basename "$skill")
    link="$dest/$name"
    if [[ $uninstall == 1 ]]; then
      if [[ -L "$link" && "$(readlink "$link")" == "$SRC/$name" ]]; then rm "$link"; echo "  removed $name"; fi
      continue
    fi
    if [[ -e "$link" && ! -L "$link" ]]; then
      echo "  skip $name: $link is a real dir" >&2
      continue
    fi
    ln -sfn "$SRC/$name" "$link"
    echo "  $name"
  done
done
