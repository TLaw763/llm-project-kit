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

# The handoff check counts session blocks (POSIX awk, no {n} intervals) and fails at three.
for d in 2026-01-01 2026-01-02; do printf '\n### %s: test (ci)\n' "$d" >> context/SESSION-HANDOFF.md; done
bash scripts/check-context.sh >/dev/null
printf '\n### 2026-01-03: test (ci)\n' >> context/SESSION-HANDOFF.md
if bash scripts/check-context.sh >/dev/null; then echo "three session blocks should fail"; exit 1; fi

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

# Collaborators: the list, and invite/accept against a fake gh that logs its calls.
export PROJECT_KIT_COLLABORATORS="$tmp/collab/list"
co="$kit/collaborators.sh"
[ -z "$(bash "$co" list)" ]
bash "$co" invite me/demo | grep -q 'no collaborators'
bash "$co" add friend-1 >/dev/null; bash "$co" add Friend-1 | grep -q 'already on the list'
bash "$co" add member >/dev/null; bash "$co" add broken >/dev/null
if bash "$co" add 'a/../b' 2>/dev/null; then echo "bad username should fail"; exit 1; fi
mkdir "$tmp/ghbin"
cat > "$tmp/ghbin/gh" <<'FAKE'
#!/usr/bin/env bash
echo "$*" >> "$GH_LOG"
case "$*" in
  *collaborators/friend-1*) echo '{"id":1}' ;;
  *collaborators/member*) ;;
  *collaborators/broken*) echo 'HTTP 404' >&2; exit 1 ;;
  *--paginate*) printf '11 Friend-1 friend-1/app\n12 stranger stranger/app\n' ;;
esac
FAKE
chmod +x "$tmp/ghbin/gh"; export GH_LOG="$tmp/gh.log"
if out="$(PATH="$tmp/ghbin:$PATH" bash "$co" invite me/demo 2>&1)"; then echo "a failed invite should fail"; exit 1; fi
grep -q 'invited: friend-1 to me/demo' <<<"$out"
grep -q 'already has access: member' <<<"$out"
grep -q 'FAILED: broken' <<<"$out"
bash "$co" remove BROKEN >/dev/null
[ "$(bash "$co" list | tr '\n' ' ')" = 'friend-1 member ' ]
out="$(PATH="$tmp/ghbin:$PATH" bash "$co" accept)"
grep -q 'accepted: friend-1/app' <<<"$out"
grep -q 'left alone: stranger/app' <<<"$out"
grep -q 'repository_invitations/11' "$GH_LOG"
! grep -q 'repository_invitations/12' "$GH_LOG" || { echo "accepted a stranger's invitation"; exit 1; }

# No stack-specific leftovers in the template.
! grep -rniE 'archicad|graphisoft' "$kit/template" || { echo "stack-specific text in template"; exit 1; }

# Project lessons file is scaffolded and required.
grep -q 'Project lessons' "$tmp/p/context/lessons.md"
grep -q 'context/lessons.md' "$tmp/p/scripts/check-context.sh"

# Plugin hooks: valid JSON; outside a kit project the start hook offers new-project, inside it stays quiet.
python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$root/hooks/hooks.json"
export PROJECT_KIT_LESSONS_DIR="$tmp/lessons"
mkdir "$tmp/plain"
out="$(printf '{"cwd":"%s"}' "$tmp/plain" | bash "$root/hooks/session-start.sh")"
grep -q 'project-kit:new-project' <<<"$out"
out="$(printf '{"cwd":"%s"}' "$tmp/p" | bash "$root/hooks/session-start.sh")"
[ -z "$out" ] || { echo "start hook should be quiet inside a kit project"; exit 1; }

# Improver: off by default, so the end hook does nothing.
bash "$root/improver/improver.sh" status | grep -q 'off'
printf '{}' | bash "$root/hooks/session-end.sh"
[ ! -e "$tmp/lessons" ]

# Improver on: the reflector updates global lessons (committed) and the project's lessons (not committed).
bash "$root/improver/improver.sh" enable >/dev/null
bash "$root/improver/improver.sh" status | grep -q 'on'
mkdir "$tmp/bin"
cat > "$tmp/bin/claude" <<'FAKE'
#!/usr/bin/env bash
cat >/dev/null
printf '<<<LESSONS\n# Lessons learned\n- Global lesson. (evidence: test; seen 1×; last 2026-01-01)\nLESSONS>>>\n<<<PROJECT\n# Project lessons\n- Project lesson. (evidence: test; seen 1×; last 2026-01-01)\nPROJECT>>>\n'
FAKE
chmod +x "$tmp/bin/claude"
for i in 1 2 3; do printf '{"type":"user","message":{"content":"prompt %s"}}\n' "$i"; done > "$tmp/t.jsonl"
PATH="$tmp/bin:$PATH" bash "$root/improver/reflect-worker.sh" "$tmp/t.jsonl" s1 "$tmp/p"
grep -q 'Global lesson' "$tmp/lessons/LESSONS.md"
[ "$(git -C "$tmp/lessons" log --oneline | wc -l)" -eq 2 ]
grep -q 'Project lesson' "$tmp/p/context/lessons.md"
git -C "$tmp/p" status --short | grep -q 'context/lessons.md'

# With lessons recorded, the start hook prints them (inside a kit project too).
out="$(printf '{"cwd":"%s"}' "$tmp/p" | bash "$root/hooks/session-start.sh")"
grep -q 'Global lesson' <<<"$out"
out="$(CLAUDE_PROJECT_DIR="$tmp/p" bash "$tmp/p/.claude/hooks/session-start.sh")"
grep -q 'Project lesson' <<<"$out"

# Short sessions are skipped; disable stops everything.
printf '{"type":"user","message":{"content":"one"}}\n' > "$tmp/short.jsonl"
PATH="$tmp/bin:$PATH" bash "$root/improver/reflect-worker.sh" "$tmp/short.jsonl" s2 "$tmp/p"
grep -q 'skip: only 1 prompts' "$tmp/lessons/reflect.log"
bash "$root/improver/improver.sh" disable >/dev/null
bash "$root/improver/improver.sh" status | grep -q 'off'

# Dashboard: builds from a registry, parses the kit files, and copies docs.
printf '# Registry\n\n| Project | Path | Repo | What it is | Added |\n|---|---|---|---|---|\n| Demo | `%s` | - | A demo | 2026-01-01 |\n| Gone | `%s/missing` | - | Not here | 2026-01-01 |\n' "$tmp/p" "$tmp" > "$tmp/reg.md"
printf '| T-001 | Demo task | feat | P1 | todo | Owner | | |\n' >> "$tmp/p/docs/tracker.md"
printf '{"Demo": {"links": [{"label": "Site", "href": "sites/demo/"}]}}' > "$tmp/extra.json"
python3 "$root/dashboard/build.py" --registry "$tmp/reg.md" --out "$tmp/dash" --extra "$tmp/extra.json" >/dev/null
python3 - "$tmp/dash/data/projects.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
demo, gone = d["projects"]
assert demo["kit"] and demo["exists"], demo
assert any(r.get("ID") == "T-001" for r in demo["tracker"]["active"]), demo["tracker"]
assert "PROJECT_STATUS.md" in demo["docs"] and "Project" in demo["facts"], demo
assert gone["exists"] is False
assert demo["links"][0]["href"] == "sites/demo/"
PY
[ -f "$tmp/dash/index.html" ] && [ -f "$tmp/dash/files/demo/PROJECT_STATUS.md" ]

# The registry status names each project's next task, using the kit's ranking.
out="$(bash "$kit/registry.sh" status)"
grep -q 'Next: T-001 Bootstrap session' <<<"$out"

# Ranking, archiving, tracker checks and task hooks; and updating projects from older releases.
# They share nothing, so they run at the same time.
bash "$root/tests/tasks.sh" & tasks=$!
bash "$root/tests/update.sh" & update=$!
failed=0; wait $tasks || failed=1; wait $update || failed=1
[ $failed -eq 0 ] || exit 1

echo "smoke: all good"
