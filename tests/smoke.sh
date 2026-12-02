#!/usr/bin/env bash
# Scaffolds a project into a temp folder and checks the result. CI runs this.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
kit="$root/skills/new-project"

bash "$kit/scaffold.sh" "$tmp/p" "Smoke & Test" >/dev/null
cd "$tmp/p"
git init -qb main && git add -A && git -c user.name=ci -c user.email=ci@example.com commit -qm init
bash scripts/check-context.sh >/dev/null
! grep -rn '{{' --include='*.md' . || { echo "unfilled placeholder"; exit 1; }
grep -q 'Smoke & Test' AGENTS.md
[ -f .gitignore ] && [ ! -f gitignore ]
out="$(CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/session-start.sh)"
grep -q 'First thing next session' <<<"$out"

# Adopt: existing files are never overwritten.
mkdir "$tmp/a" && echo keep > "$tmp/a/README.md"
out="$(bash "$kit/scaffold.sh" "$tmp/a" a)"
grep -q 'skipped' <<<"$out"
[ "$(cat "$tmp/a/README.md")" = keep ]

# Registry: add, update in place, status.
export PROJECT_KIT_REGISTRY="$tmp/reg.md"
bash "$kit/registry.sh" add p "$tmp/p" - "one | two" >/dev/null
bash "$kit/registry.sh" add p2 "$tmp/p" - "renamed" >/dev/null
[ "$(bash "$kit/registry.sh" list | wc -l)" -eq 1 ]
out="$(bash "$kit/registry.sh" status)"
grep -q 'Bootstrap' <<<"$out"

# No stack-specific leftovers in the template.
! grep -rniE 'archicad|graphisoft' "$kit/template" || { echo "stack-specific text in template"; exit 1; }
echo "smoke: all good"
