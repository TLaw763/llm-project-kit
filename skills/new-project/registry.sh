#!/usr/bin/env bash
# The cross-project registry: one Markdown table listing every project run with
# the project kit on this machine. ~/.claude/CLAUDE.md can import it, so every
# Claude session knows which projects exist and where they live.
#
# Usage:
#   bash registry.sh path                              print the registry file path
#   bash registry.sh add <name> <dir> <repo-url|-> <what it is>
#   bash registry.sh list                              print the table rows
#   bash registry.sh status [--fetch]                  compact status of every project
#
# Override the location with PROJECT_KIT_REGISTRY.
set -uo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
reg="${PROJECT_KIT_REGISTRY:-$HOME/.claude/project-kit/projects.md}"

init() {
  [ -f "$reg" ] && return
  mkdir -p "$(dirname "$reg")"
  cat > "$reg" <<'MD'
# Project registry

Projects on this machine that run on the project kit. Each one has `AGENTS.md`, `PROJECT_STATUS.md` and `context/SESSION-HANDOFF.md` at its root: that is where its state lives, not here. To work on one, open a session in its folder and say "pick up where we left off". For an overview of all of them, use the project-kit `projects` skill. This file is maintained by the project-kit `registry.sh`; keep one row per project.

| Project | Path | Repo | What it is | Added |
|---|---|---|---|---|
MD
}

rows() { [ -f "$reg" ] && grep -E '^\| ' "$reg" | grep -vE '^\| *(Project *\| *Path *\||:?---)' ; }

field() { awk -F'|' -v n="$1" '{ gsub(/^ +| +$/, "", $(n+1)); print $(n+1) }'; }

case "${1:-}" in
  path) echo "$reg" ;;
  add)
    name="${2:?name}"; dir="${3:?dir}"; repo="${4:--}"; what="${5:-}"
    dir="$(cd "$dir" && pwd)" || exit 1
    clean() { printf '%s' "$1" | tr '|\n' '/ '; }
    init
    row="| $(clean "$name") | \`$dir\` | $(clean "$repo") | $(clean "$what") | $(date +%Y-%m-%d) |"
    tmp="$(mktemp)"
    if grep -qF "| \`$dir\` |" "$reg"; then
      # Same folder already registered: replace its row.
      awk -v d="| \`$dir\` |" -v r="$row" 'index($0, d) { print r; next } { print }' "$reg" > "$tmp" && mv "$tmp" "$reg"
      echo "updated: $name ($dir) in $reg"
    else
      printf '%s\n' "$row" >> "$reg"; rm -f "$tmp"
      echo "added: $name ($dir) to $reg"
    fi
    ;;
  list) rows ;;
  status)
    fetch=0; [ "${2:-}" = "--fetch" ] && fetch=1
    [ -f "$reg" ] || { echo "No registry yet at $reg"; exit 0; }
    installed="$(sed -n 's/^ *"version": *"\([^"]*\)".*/\1/p' "$here/../../.claude-plugin/plugin.json" 2>/dev/null | head -n 1)"
    rows | while IFS= read -r line; do
      name="$(printf '%s' "$line" | field 1)"
      dir="$(printf '%s' "$line" | field 2 | tr -d '`')"
      echo "=== $name  ($dir)"
      if [ ! -d "$dir" ]; then echo "  folder missing on this machine"; continue; fi
      (
        cd "$dir" || exit 0
        [ -f PROJECT_STATUS.md ] && {
          grep -m1 '^\*\*Last updated:\*\*' PROJECT_STATUS.md | sed 's/^/  /'
          grep -m1 '^| \*\*Status\*\*' PROJECT_STATUS.md | sed 's/^/  /'
          grep -m1 '^| \*\*Phase\*\*' PROJECT_STATUS.md | sed 's/^/  /'
        }
        # The kit version it's on, against the installed one.
        if [ -f AGENTS.md ] && [ -f context/SESSION-HANDOFF.md ]; then
          on="$(sed -n 's/^version: *//p' .project-kit 2>/dev/null | head -n 1 | tr -d '\r')"
          if [ -z "$on" ]; then echo "  kit: from before 1.4.0 ($installed is installed: use the update-project skill)"
          elif [ "$on" = "$installed" ]; then echo "  kit: $on"
          else echo "  kit: $on ($installed is installed)"; fi
        fi
        # Fetch first: the next task depends on which branches exist.
        if [ $fetch -eq 1 ] && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then git fetch -q 2>/dev/null; fi
        [ -f docs/tracker.md ] && bash "$here/template/scripts/next-task.sh" --root . --brief 2>/dev/null | head -n 1 | cut -c1-200 | sed 's/^/  /'
        [ -f context/SESSION-HANDOFF.md ] && {
          echo "  first thing next session:"
          awk '/^## First thing next session/{p=1; next} /^## /{if(p) exit} p && NF' context/SESSION-HANDOFF.md | head -n 3 | cut -c1-200 | sed 's/^/    /'
        }
        if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
          br="$(git branch --show-current)"
          dirty="$(git status --porcelain | wc -l | tr -d ' ')"
          track="$(git rev-list --left-right --count "HEAD...@{upstream}" 2>/dev/null | awk '{print "ahead " $1 ", behind " $2}')"
          echo "  git: $br, $dirty uncommitted, ${track:-no upstream}"
          if command -v gh >/dev/null 2>&1 && git remote get-url origin >/dev/null 2>&1; then
            prs="$(gh pr list --limit 20 --json number,title --jq '.[] | "#\(.number) \(.title)"' 2>/dev/null)"
            [ -n "$prs" ] && { echo "  open PRs:"; printf '%s\n' "$prs" | sed 's/^/    /'; }
          fi
        fi
      )
    done
    ;;
  *) sed -n '2,13p' "$0"; exit 1 ;;
esac
