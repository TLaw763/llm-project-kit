#!/usr/bin/env bash
# Turns the project-kit lessons improver on or off, and shows its state.
# Usage: bash improver.sh enable | disable | status
#
# Off by default. While on, every Claude Code session that ends with at least 3 prompts
# starts one background `claude -p` call (Sonnet by default) on the user's own sign-in.
set -euo pipefail
dir="${PROJECT_KIT_LESSONS_DIR:-$HOME/.claude/project-kit/lessons}"
lessons="$dir/LESSONS.md"

case "${1:-status}" in
  enable)
    mkdir -p "$dir"
    rm -f "$dir/.disabled"
    if [ ! -f "$lessons" ]; then
      printf '# Lessons learned across Claude Code sessions (auto-maintained by the project-kit improver)\n' > "$lessons"
    fi
    if [ ! -d "$dir/.git" ]; then
      git -C "$dir" init -q -b main
      printf '.lock.d/\n.input\nreflect.log\n' > "$dir/.gitignore"
      git -C "$dir" add -A
      git -C "$dir" -c user.name=project-kit -c user.email=project-kit@localhost commit -qm "improver: start"
    fi
    # Commits made by the reflector need an identity even where git has none set globally.
    git -C "$dir" config user.name >/dev/null || git -C "$dir" config user.name project-kit
    git -C "$dir" config user.email >/dev/null || git -C "$dir" config user.email project-kit@localhost
    echo "improver: on. Lessons: $lessons"
    ;;
  disable)
    if [ -d "$dir" ]; then touch "$dir/.disabled"; fi
    echo "improver: off. Lessons are kept in $dir; 'enable' turns it back on."
    ;;
  status)
    if [ -f "$lessons" ] && [ ! -e "$dir/.disabled" ]; then
      echo "improver: on ($(grep -c '^- ' "$lessons" || true) global lessons in $lessons)"
      if [ -f "$dir/reflect.log" ]; then
        echo "last runs:"
        tail -n 5 "$dir/reflect.log" | grep -v '^Warning' || true
      fi
    else
      echo "improver: off"
    fi
    ;;
  *) echo "usage: improver.sh enable | disable | status" >&2; exit 2 ;;
esac
