#!/usr/bin/env bash
# Scaffolds a project into a temp folder and checks the result. CI runs this.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
kit="$root/skills/new-project"

export PROJECT_KIT_REGISTRY="$tmp/reg.md"   # never this machine's own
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
bash "$kit/registry.sh" add p "$tmp/p" - "one | two" >/dev/null
bash "$kit/registry.sh" add p2 "$tmp/p" - "renamed" >/dev/null
[ "$(bash "$kit/registry.sh" list | wc -l)" -eq 1 ]
out="$(bash "$kit/registry.sh" status)"
grep -q 'Bootstrap' <<<"$out"

# Project codes: made from the name, different across the registry, and the project's own doesn't count.
code() { bash "$kit/project-code.sh" suggest "$@"; }
grep -q '^\*\*Project code:\*\* ST$' "$tmp/p/docs/tracker.md"
[ "$(code 'Smoke & Test' "$tmp/p")" = ST ] && [ "$(code 'Smoke & Test')" = SMO ] && [ "$(code Demo)" = DEM ] && [ "$(code a)" = AX ]
if out="$(bash "$kit/scaffold.sh" "$tmp/taken" Other ST 2>&1)"; then echo "a code in use should fail"; exit 1; fi
grep -q 'ST is already used by' <<<"$out"; [ ! -e "$tmp/taken/AGENTS.md" ]
if bash "$kit/scaffold.sh" "$tmp/taken" Other ab >/dev/null 2>&1; then echo "a code in small letters should fail"; exit 1; fi
bash "$kit/scaffold.sh" "$tmp/chosen" Other OTH >/dev/null; grep -q '^| OTH-FND-01 | Bootstrap' "$tmp/chosen/docs/tracker.md"
# Scaffolding again keeps the project's own code.
rm "$tmp/chosen/PROJECT_STATUS.md"; bash "$kit/scaffold.sh" "$tmp/chosen" Other >/dev/null; grep -q 'OTH-FND-01' "$tmp/chosen/PROJECT_STATUS.md"
if bash "$kit/scaffold.sh" "$tmp/chosen" Other NEW >/dev/null 2>&1; then echo "a second code should fail"; exit 1; fi

# The grill is required in the places that start a project or a large plan.
grep -q 'grill the owner before writing the plan' "$tmp/p/AGENTS.md"
grep -q "isn't optional" "$kit/SKILL.md"; grep -q 'grill.md' "$tmp/p/docs/process/bootstrap.md"
[ -f "$tmp/p/.claude/commands/grill.md" ] && [ -f "$tmp/p/docs/process/naming.md" ]

# No stack-specific leftovers in the template.
! grep -rniE 'archicad|graphisoft' "$kit/template" || { echo "stack-specific text in template"; exit 1; }

# Project lessons file is scaffolded and required.
grep -q 'Project lessons' "$tmp/p/context/lessons.md"
grep -q 'context/lessons.md' "$tmp/p/scripts/check-context.sh"

# The orchestration policy is scaffolded, AGENTS.md points to it, and the skill's fallback path exists.
[ -f "$tmp/p/docs/process/orchestration.md" ]
grep -q 'docs/process/orchestration.md' "$tmp/p/AGENTS.md"
[ -f "$root/skills/orchestrate/../new-project/template/docs/process/orchestration.md" ]
grep -qF '../new-project/template/docs/process/orchestration.md' "$root/skills/orchestrate/SKILL.md"

# The limits an owner can change: three defaults in the policy's stop points, and one rule that changes them.
policy="$tmp/p/docs/process/orchestration.md"
[ "$(sed -n '/^## 6/,/^## 7/p' "$policy" | grep -c '^- .*(\*default\*')" -eq 3 ]
[ "$(sed -n '/^### R-NNN: Delegation limits/,/^```/p' "$policy" | grep -cE '(out of allowance|Effort above medium|round of corrections):\*\*')" -eq 3 ]
grep -q '^- \*\*Parallel delegates:\*\*' "$policy"
grep -q 'Delegation limits' "$root/skills/orchestrate/SKILL.md"

# Plugin hooks: valid JSON; outside a kit project the start hook offers new-project, inside it stays quiet.
python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$root/hooks/hooks.json"
export PROJECT_KIT_LESSONS_DIR="$tmp/lessons"
mkdir "$tmp/plain"
out="$(printf '{"cwd":"%s"}' "$tmp/plain" | bash "$root/hooks/session-start.sh")"
grep -q 'project-kit:new-project' <<<"$out"
# It checks the idea before it offers the setup; the skill and a project's AGENTS.md say the same.
grep -q 'check the idea first.*offer once' <<<"$out"
grep -q '^## 0. Check the idea, offer, then lead' "$kit/SKILL.md"
grep -q 'A big new idea.*check it first' "$tmp/p/AGENTS.md"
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
assert any(r.get("ID") == "ST-FND-01" for r in demo["tracker"]["active"]), demo["tracker"]
assert "PROJECT_STATUS.md" in demo["docs"] and "Project" in demo["facts"], demo
assert gone["exists"] is False
assert demo["links"][0]["href"] == "sites/demo/"
PY
[ -f "$tmp/dash/index.html" ] && [ -f "$tmp/dash/files/demo/PROJECT_STATUS.md" ]

# The registry status names each project's next task, using the kit's ranking.
out="$(bash "$kit/registry.sh" status)"
grep -q 'Next: ST-FND-01 Bootstrap session' <<<"$out"

# Ranking, archiving, tracker checks and task hooks; and updating projects from older releases.
# They share nothing, so they run at the same time.
bash "$root/tests/tasks.sh" & tasks=$!
bash "$root/tests/update.sh" & update=$!
failed=0; wait $tasks || failed=1; wait $update || failed=1
[ $failed -eq 0 ] || exit 1

echo "smoke: all good"
