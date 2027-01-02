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
# Only the table's header is skipped, not a project whose name starts with "Project".
mkdir "$tmp/px"; printf '| ID | Item | Status |\n|---|---|---|\n| PX-FND-01 | Run `make_report.py` and _check_ it | todo |\n' > "$tmp/px/t.md"
mkdir "$tmp/px/docs"; mv "$tmp/px/t.md" "$tmp/px/docs/tracker.md"
PROJECT_KIT_REGISTRY="$tmp/px.md" bash "$kit/registry.sh" add "Project Example" "$tmp/px" - x >/dev/null
[ "$(PROJECT_KIT_REGISTRY="$tmp/px.md" bash "$kit/registry.sh" list | wc -l)" -eq 1 ]
# A title keeps the underscores inside its words and loses the ones that mean emphasis.
python3 "$root/dashboard/build.py" --registry "$tmp/px.md" --out "$tmp/pxd" >/dev/null
grep -q '"title": "Run make_report.py and check it"' "$tmp/pxd/data/projects.json"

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

# Agents write to each other compactly; what people read stays in plain English.
grep -q '^SEEN: ' "$tmp/p/docs/process/orchestration.md"; grep -q 'a person reads stays in plain English' "$tmp/p/docs/process/orchestration.md"

# The session steps are in their own file. Every section AGENTS.md and the commands name exists there.
steps="$tmp/p/docs/process/sessions.md"; n=0
while IFS= read -r section; do
  grep -qxF "## $section" "$steps" || { echo "sessions.md lacks: $section"; exit 1; }; n=$((n + 1))
done < <(sed -n '/^| The owner says/,/^$/s/^| .* | \(.*\) |$/\1/p' "$tmp/p/AGENTS.md" | grep -v '^Section$'; sed -n 's/^Follow "\([^"]*\)" in `docs.process.sessions.md`.*/\1/p' "$tmp/p/.claude/commands/"*.md)
[ "$n" -eq 9 ] || { echo "expected 9 references to sessions.md, found $n"; exit 1; }
# AGENTS.md is sent with every step, so it stays small. Long sessions summarise themselves.
[ "$(wc -c < "$tmp/p/AGENTS.md")" -le 16000 ] || { echo "AGENTS.md is over 16000 bytes: move detail to docs/process/"; exit 1; }
python3 -c 'import json,sys; assert int(json.load(open(sys.argv[1]))["env"]["CLAUDE_CODE_AUTO_COMPACT_WINDOW"]) >= 100000' "$tmp/p/.claude/settings.json"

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

# The map's page files, its tasks, and a theme only when one is given.
for f in graph.js map.js map.css theme.css; do [ -f "$tmp/dash/$f" ]; done
[ ! -s "$tmp/dash/theme.css" ]
printf ':root{--accent:#123456}\n' > "$tmp/theme.css"

# Branches on the map. One merge commit, one squash, one open branch, one left behind after its
# squash, and a commit that only mentions an open pull request. Git alone first, then with GitHub.
g() { git -C "$tmp/h" -c user.name=ci -c user.email=ci@example.com "$@"; }
add() { echo "$1" > "$tmp/h/$1"; g add -A; g commit -qm "$2"; }
cp -r "$tmp/p" "$tmp/h"; g switch -qC main; add one "one"
# An old commit message that isn't UTF-8 must not stop the build.
echo odd > "$tmp/h/odd"; g add -A; printf 'caf\351' > "$tmp/msg"; g commit -qF "$tmp/msg" 2>/dev/null
g switch -qc feat/T-001-merged; add two "two"; g switch -q main; add three "three"
g merge -q --no-ff -m "Merge pull request #1 from me/feat/T-001-merged" feat/T-001-merged
g branch -qD feat/T-001-merged
g switch -qc feat/squashed; add four "four"; add five "five"; g switch -q main
fork="$(g rev-parse HEAD)"; add six "six"
g merge -q --squash feat/squashed >/dev/null 2>&1; g commit -qm "Squashed work (#2)"; squash="$(g rev-parse HEAD)"
g switch -qc feat/open; add seven "seven"; g switch -q main; add eight "docs: that one is in review (#3)"
g tag v1
printf '# Registry\n\n| Project | Path | Repo | What it is | Added |\n|---|---|---|---|---|\n| Hist | `%s/h` | - | Git | 2026-01-01 |\n' "$tmp" > "$tmp/hist.md"
cat > "$tmp/bin/gh" <<FAKE
#!/usr/bin/env bash
cat <<'JSON'
{"data":{"repository":{"pullRequests":{"nodes":[
{"number":3,"title":"Open work","state":"OPEN","headRefName":"feat/open","headRefOid":"$(g rev-parse feat/open)","baseRefName":"main","mergeCommit":null,
 "first":{"totalCount":1,"nodes":[{"commit":{"parents":{"nodes":[{"oid":"$squash"}]}}}]},"commits":{"nodes":[]}},
{"number":1,"title":"An older one with the same name","state":"CLOSED","headRefName":"feat/squashed","headRefOid":"cccccccccccc","baseRefName":"main","mergeCommit":null,
 "first":{"totalCount":0,"nodes":[]},"commits":{"nodes":[]}},
{"number":2,"title":"Squashed work","state":"MERGED","headRefName":"feat/squashed","headRefOid":"$(g rev-parse feat/squashed)","baseRefName":"main","mergeCommit":{"oid":"$squash"},
 "first":{"totalCount":2,"nodes":[{"commit":{"parents":{"nodes":[{"oid":"$fork"}]}}}]},
 "commits":{"nodes":[{"commit":{"oid":"aaaaaaaaaaaa","messageHeadline":"four","committedDate":"2026-01-01T10:00:00Z"}},{"commit":{"oid":"bbbbbbbbbbbb","messageHeadline":"five","committedDate":"2026-01-01T11:00:00Z"}}]}}
]}}}}
JSON
FAKE
chmod +x "$tmp/bin/gh"
python3 "$root/dashboard/build.py" --registry "$tmp/hist.md" --out "$tmp/git" --theme "$tmp/theme.css" >/dev/null
PATH="$tmp/bin:$PATH" python3 "$root/dashboard/build.py" --registry "$tmp/hist.md" --out "$tmp/hub" --github >/dev/null
grep -q 123456 "$tmp/git/theme.css"
if python3 "$root/dashboard/build.py" --registry "$tmp/hist.md" --out "$tmp/no" --theme "$tmp/none.css" 2>/dev/null; then echo "a missing theme should fail"; exit 1; fi
python3 - "$tmp/dash/data/projects.json" "$tmp/git/data/projects.json" "$tmp/hub/data/projects.json" <<'PY'
import json, sys
demo, plain, hub = (json.load(open(f))["projects"][0] for f in sys.argv[1:])
t = {x["id"]: x for x in demo["tasks"]}
assert t["T-001"]["title"] == "Demo task" and t["ST-FND-01"]["rank"] == 1, t
def look(p):
    h = p["history"]; text = [c["text"].replace("\ufffd", "é") for c in h["commits"]]   # some Git versions repair it
    assert h["main"] == "main" and h["commits"][-1]["tags"] == ["v1"], h
    return {b["title"]: (b["name"], text[b["from"]], None if b["into"] is None else text[b["into"]], [c["text"] for c in b["commits"]], b["tasks"]) for b in h["branches"]}
p, h = look(plain), look(hub)
merged = ("feat/T-001-merged", "café", "Merge pull request #1 from me/feat/T-001-merged", ["two"], ["T-001"])
assert p["two"] == merged and h["two"] == merged, (p, h)
# Git alone knows where a squash landed; GitHub knows where it left and what was on it.
assert p["Squashed work"] == ("", "six", "Squashed work (#2)", [], []), p
assert h["Squashed work"] == ("feat/squashed", "Merge pull request #1 from me/feat/T-001-merged", "Squashed work (#2)", ["four", "five"], []), h
assert p["seven"][:3] == ("feat/open", "Squashed work (#2)", None) and h["Open work"][:3] == ("feat/open", "Squashed work (#2)", None), (p, h)
assert "five" not in p and "five" not in h, "a branch whose work is on main isn't open"
assert not any("in review" in k for k in h) and len(h) == 3, h
PY

# The map's layouts. CI has node; without it they're skipped here.
if command -v node >/dev/null; then node --test "$root/tests/map.test.cjs" >"$tmp/map.log" || { cat "$tmp/map.log"; exit 1; }
else echo "smoke: no node here, so tests/map.test.cjs was skipped"; fi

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
