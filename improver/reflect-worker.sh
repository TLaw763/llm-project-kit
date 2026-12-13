#!/usr/bin/env bash
# Background reflector: updates the lessons from one finished session transcript.
#  - global lessons:  $PROJECT_KIT_LESSONS_DIR/LESSONS.md (git-tracked there, one commit per update)
#  - project lessons: <project>/context/lessons.md, when the session ran in a kit project.
#    Written to the working tree only; the project's wrap-up commits it.
# Usage: reflect-worker.sh <transcript.jsonl> <session-id> [<session cwd>]
set -u
here="$(cd "$(dirname "$0")" && pwd)"
dir="${PROJECT_KIT_LESSONS_DIR:-$HOME/.claude/project-kit/lessons}"
lessons="$dir/LESSONS.md"; logf="$dir/reflect.log"
transcript="${1:?transcript}"; sid="${2:-?}"; cwd="${3:-}"
min_prompts="${PROJECT_KIT_MIN_PROMPTS:-3}"
model="${PROJECT_KIT_REFLECT_MODEL:-sonnet}"
export PROJECT_KIT_REFLECT=1   # stops the plugin's own hooks firing inside the nested claude run
log() { echo "$(date '+%F %T') [$sid] $*" >> "$logf"; }

[ -f "$lessons" ] && [ ! -e "$dir/.disabled" ] || exit 0
[ -f "$transcript" ] || { log "no transcript"; exit 0; }

# Portable lock (no flock on macOS): mkdir is atomic. Stale after 15 minutes.
lockd="$dir/.lock.d"; waited=0
until mkdir "$lockd" 2>/dev/null; do
  if [ -n "$(find "$lockd" -maxdepth 0 -mmin +15 2>/dev/null)" ]; then rmdir "$lockd" 2>/dev/null; continue; fi
  sleep 5; waited=$((waited + 5))
  [ "$waited" -ge 600 ] && { log "lock timeout"; exit 0; }
done
trap 'rmdir "$lockd" 2>/dev/null' EXIT

condensed="$(python3 -I "$here/condense.py" "$transcript")" || { log "condense failed"; exit 0; }
n="$(head -1 <<<"$condensed" | sed 's/#PROMPTS=//')"
[ "${n:-0}" -ge "$min_prompts" ] || { log "skip: only $n prompts"; exit 0; }

# A kit project gets its own lessons file.
project=""; plessons=""
if [ -n "$cwd" ]; then
  root="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || printf '%s' "$cwd")"
  if [ -f "$root/AGENTS.md" ] && [ -f "$root/context/lessons.md" ]; then
    project="$root"; plessons="$root/context/lessons.md"
  fi
fi

{
  printf 'Today: %s\n\n=== CURRENT GLOBAL LESSONS ===\n%s\n\n' "$(date +%F)" "$(cat "$lessons")"
  if [ -n "$project" ]; then
    printf '=== CURRENT PROJECT LESSONS (%s) ===\n%s\n\n' "$(basename "$project")" "$(cat "$plessons")"
  else
    printf '=== CURRENT PROJECT LESSONS ===\n(none: this session was not in a project-kit project; output no PROJECT block)\n\n'
  fi
  printf '=== TRANSCRIPT ===\n%s\n' "$(tail -n +2 <<<"$condensed")"
} > "$dir/.input"

to=()
command -v timeout >/dev/null 2>&1 && to=(timeout 300)
out="$(cd "$dir" && ${to[@]+"${to[@]}"} claude -p --model "$model" --tools "" --strict-mcp-config --no-session-persistence \
        --system-prompt "$(cat "$here/prompt.md")" < "$dir/.input" 2>>"$logf")" || { log "claude failed"; rm -f "$dir/.input"; exit 0; }
rm -f "$dir/.input"

if grep -qx 'NO_CHANGE' <<<"$out"; then log "no change"; exit 0; fi

block() { awk -v s="<<<$1" -v e="$1>>>" '$0==s{f=1;next} $0==e{f=0} f' <<<"$out"; }

new="$(block LESSONS)"
if [ -n "$new" ]; then
  if head -1 <<<"$new" | grep -q '^# '; then
    printf '%s\n' "$new" > "$lessons"
    git -C "$dir" add LESSONS.md && git -C "$dir" commit -qm "reflect: session $sid" \
      && log "global updated ($(grep -c '^- ' "$lessons") lessons)"
  else
    log "bad global block, ignored"
  fi
fi

if [ -n "$project" ]; then
  newp="$(block PROJECT)"
  if [ -n "$newp" ]; then
    if head -1 <<<"$newp" | grep -q '^# '; then
      printf '%s\n' "$newp" > "$plessons"
      log "project $(basename "$project") updated ($(grep -c '^- ' "$plessons") lessons; uncommitted)"
    else
      log "bad project block, ignored"
    fi
  fi
fi
exit 0
