#!/usr/bin/env bash
# project-kit SessionStart hook (plugin-wide). Prints, into the new session's context:
#  1. the global lessons library, if the improver is enabled (improver/improver.sh enable);
#  2. outside a kit project, a short instruction to check a new project idea first, and then
#     offer the new-project skill once.
# Read-only, quick, and silent on any error.
[ -n "${PROJECT_KIT_REFLECT:-}" ] && exit 0

input="$(cat 2>/dev/null || true)"
cwd=""
if command -v jq >/dev/null 2>&1; then
  cwd="$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null || true)"
fi
[ -n "$cwd" ] || cwd="${CLAUDE_PROJECT_DIR:-$PWD}"

lessons_dir="${PROJECT_KIT_LESSONS_DIR:-$HOME/.claude/project-kit/lessons}"
lessons="$lessons_dir/LESSONS.md"
if [ -f "$lessons" ] && [ ! -e "$lessons_dir/.disabled" ] && grep -q '^- ' "$lessons"; then
  echo "Lessons learned from earlier sessions with this user (evidence-based, auto-maintained by the project-kit improver; follow them unless the user says otherwise):"
  cat "$lessons"
  echo
fi

root="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || printf '%s' "$cwd")"
if [ -f "$root/AGENTS.md" ] && [ -f "$root/context/SESSION-HANDOFF.md" ]; then
  exit 0   # already a kit project; its own hook gives the briefing
fi

cat <<'EOF'
project-kit: if this session turns into starting a new project (the user wants to build, start or create a new app, site, tool, service or platform, or to combine, rebuild or replace existing projects with a new one), check the idea first, at its first mention and before any setup, plan or detailed questions. In a few lines, say what it is really for, whether something already does it, the simplest way to get it, what it will cost to keep running, and whether you would do it. Ask two questions at most. "Don't build this" is a normal answer. Then the user decides. If they go ahead, offer once, in one yes/no question, to set it up with the `project-kit:new-project` skill so the plan, decisions, tracker and handoff live in the repo from day one. If they say yes, let that skill lead the inception and carry over what was already discussed. If they say no, don't offer again this session. Don't offer for questions or small tasks in existing projects.
EOF
exit 0
