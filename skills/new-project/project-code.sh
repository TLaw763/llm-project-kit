#!/usr/bin/env bash
# Project codes: the first part of task IDs, such as APP in APP-PAY-05.
#
#   bash project-code.sh suggest <project-name> [project-dir]
#       a code made from the name that no other registered project uses:
#       "Smoke & Test" gives ST, "Demo" gives DEM, or DEMO if DEM is taken
#   bash project-code.sh used [project-dir]
#       the codes in use, one per line: code <tab> folder
#   bash project-code.sh of <project-dir>
#       the code in the project's own tracker, or nothing
#
# project-dir is the project the code is for; its own code doesn't count as taken. Codes are
# read from docs/tracker.md of the projects in this machine's registry: the folder itself, its
# other worktrees, the remote's main branch and kit update branches, because an update that isn't
# merged yet has taken its code too. Read-only.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

code_in() { sed -nE 's/^[[:space:]]*[*][*]Project code:[*][*][ `]*([A-Z][A-Z0-9]+).*/\1/p' | head -n 1; }
# Every code a project folder has or is about to get.
codes_of() {
  local dir=$1 prefix tree ref
  [ ! -f "$dir/docs/tracker.md" ] || code_in < "$dir/docs/tracker.md"
  prefix="$(git -C "$dir" rev-parse --show-prefix 2>/dev/null)" || return 0
  git -C "$dir" worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r tree; do
    [ ! -f "$tree/${prefix}docs/tracker.md" ] || code_in < "$tree/${prefix}docs/tracker.md"
  done
  { echo refs/remotes/origin/HEAD; git -C "$dir" for-each-ref --format='%(refname)' 'refs/heads/chore/project-kit-*' 'refs/remotes/*/chore/project-kit-*'; } |
    while IFS= read -r ref; do git -C "$dir" show "$ref:${prefix}docs/tracker.md" 2>/dev/null | code_in || true; done
}

used() {
  local own="" dir
  [ -z "${1:-}" ] || own="$(cd "$1" 2>/dev/null && pwd -P || true)"
  { bash "$here/registry.sh" list || true; } | awk -F'|' '{ gsub(/^[ `]+|[ `]+$/, "", $3); print $3 }' | while IFS= read -r dir; do
    [ -d "$dir" ] && [ "$(cd "$dir" && pwd -P)" != "$own" ] || continue
    codes_of "$dir" | sort -u | while IFS= read -r code; do printf '%s\t%s\n' "$code" "$dir"; done
  done
}

candidates() {
  printf '%s\n' "$1" | LC_ALL=C awk '
  NR == 1 {
    n = split(toupper($0), word, /[^A-Z0-9]+/); initials = ""; count = 0; first = ""
    for (i = 1; i <= n; i++) {
      sub(/^[0-9]+/, "", word[i])
      if (word[i] == "") continue
      if (first == "") first = word[i]
      if (++count <= 4) initials = initials substr(word[i], 1, 1)
    }
    code = count > 1 ? initials : substr(first, 1, 3)
    while (length(code) < 2) code = code "X"
    print code
    for (i = 3; i <= 5 && i <= length(first); i++) print substr(first, 1, i)
    for (i = 2; i <= 99; i++) print code i
  }'
}

case "${1:-}" in
  of) [ ! -f "${2:?usage: project-code.sh of <project-dir>}/docs/tracker.md" ] || code_in < "$2/docs/tracker.md" ;;
  used) used "${2:-}" ;;
  suggest)
    : "${2:?usage: project-code.sh suggest <project-name> [project-dir]}"
    taken="$(used "${3:-}" | cut -f1)"
    while IFS= read -r code; do
      if ! grep -qxF "$code" <<<"$taken"; then echo "$code"; exit 0; fi
    done <<<"$(candidates "$2")"
    echo "project-code: no free code for $2; choose one by hand" >&2; exit 1 ;;
  *) awk 'NR > 1 { if (!/^#/) exit; sub(/^# ?/, ""); print }' "$0" >&2; exit 2 ;;
esac
