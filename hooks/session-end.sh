#!/usr/bin/env bash
# project-kit SessionEnd hook (plugin-wide). If the improver is enabled, hands the
# finished session to the background reflector and returns at once.
[ -n "${PROJECT_KIT_REFLECT:-}" ] && exit 0
lessons_dir="${PROJECT_KIT_LESSONS_DIR:-$HOME/.claude/project-kit/lessons}"
[ -f "$lessons_dir/LESSONS.md" ] && [ ! -e "$lessons_dir/.disabled" ] || exit 0
command -v jq >/dev/null 2>&1 || exit 0

input="$(cat)"
transcript="$(jq -r '.transcript_path // empty' <<<"$input")"
session="$(jq -r '.session_id // "?"' <<<"$input")"
cwd="$(jq -r '.cwd // empty' <<<"$input")"
[ -n "$transcript" ] || exit 0

worker="$(cd "$(dirname "$0")/../improver" && pwd)/reflect-worker.sh"
# setsid is Linux-only; on macOS nohup alone keeps the worker alive after the session exits.
if command -v setsid >/dev/null 2>&1; then
  setsid nohup bash "$worker" "$transcript" "$session" "$cwd" >/dev/null 2>&1 </dev/null &
else
  nohup bash "$worker" "$transcript" "$session" "$cwd" >/dev/null 2>&1 </dev/null &
fi
exit 0
