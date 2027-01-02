#!/usr/bin/env bash
# Tests the update command on projects scaffolded from every release. smoke.sh runs this.
# PYTHON=/path/to/python3 uses another Python.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export GIT_AUTHOR_NAME=ci GIT_AUTHOR_EMAIL=ci@example.com GIT_COMMITTER_NAME=ci GIT_COMMITTER_EMAIL=ci@example.com
export GIT_CONFIG_GLOBAL=/dev/null TMPDIR="$tmp"
py="${PYTHON:-python3}" kit="$root/skills/new-project"
export PROJECT_KIT_REGISTRY="$tmp/reg.md"   # never this machine's own

fail() { echo "update: $*" >&2; exit 1; }
has() { grep -qF -- "$2" <<<"$1" || fail "expected '$2' in: $1"; }
hasnt() { ! grep -qF -- "$2" <<<"$1" || fail "did not expect '$2' in: $1"; }
is() { [ "$1" = "$2" ] || fail "$3: expected '$2', got '$1'"; }
update() { "$py" "$root/skills/update-project/update.py" "$@"; }
# old <version> <folder> <name>: a project as that release scaffolded it, with a remote.
old() {
  local v; mkdir -p "$2"
  for v in 1.0.0 1.0.1 1.1.0 1.3.0 1.5.0 1.6.0; do
    cp -R "$kit/history/$v/." "$2/"
    [ "$v" != "$1" ] || break
  done
  mv "$2/gitignore" "$2/.gitignore"
  grep -rl '{{' "$2" | while IFS= read -r f; do sed -e "s/{{PROJECT_NAME}}/$3/g" -e 's/{{DATE}}/2026-12-03/g' "$f" > "$tmp/f"; cp "$tmp/f" "$f"; done
  git -C "$2" init -qb main; save "$2" init
  # Like a real remote: its HEAD is main whatever this machine's default branch is. The fetch is there
  # because newer Git records origin/HEAD on the first one, which would look like a change later.
  git init -q --bare -b main "$2.git"; git -C "$2" remote add origin "$2.git"; git -C "$2" push -q origin main
  git -C "$2" fetch -q origin
}
save() { git -C "$1" add -A; git -C "$1" commit -qm "$2"; }
push() { save "$1" "$2"; git -C "$1" push -q origin main; }
# apply <project> <worktree> [options]: prints the output; $rc holds the exit code.
apply() { local p=$1 w=$2; shift 2; rc=0; out="$(update apply "$p" --worktree "$w" "$@" 2>&1)" || rc=$?; }

template="$(cd "$kit/template" && find . -type f -exec cksum {} + | sort)"
update snapshot --check || fail 'the template and history/ differ'
now="$("$py" -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$root/.claude-plugin/plugin.json")"
is "$(sed -n 's/^version: //p' "$root/.project-kit")" "$now" "this repo's own stamp"

# A new project is stamped and up to date. Scaffolding over an old project doesn't stamp it.
bash "$kit/scaffold.sh" "$tmp/new" 'A & B / C' >/dev/null
git -C "$tmp/new" init -qb main; save "$tmp/new" init
has "$(update plan "$tmp/new")" 'up to date'
has "$(cat "$tmp/new/.project-kit")" 'name: A & B / C'

# Every release, unedited, ends up with the files of a new project.
bash "$kit/scaffold.sh" "$tmp/want" 'Demo One' >/dev/null
for v in 1.0.0 1.0.1 1.1.0 1.3.0 1.6.0; do
  old "$v" "$tmp/p-$v" 'Demo One'
  before="$(git -C "$tmp/p-$v" for-each-ref; git -C "$tmp/p-$v" status --porcelain; ls -a "$tmp/p-$v")"
  has "$(update plan "$tmp/p-$v")" "kit version: $v (worked out"
  is "$(git -C "$tmp/p-$v" for-each-ref; git -C "$tmp/p-$v" status --porcelain; ls -a "$tmp/p-$v")" "$before" 'plan changes nothing'
  apply "$tmp/p-$v" "$tmp/w-$v"; is "$rc" 0 "apply from $v: $out"
  while IFS= read -r f; do
    case "$f" in ./context/working-rules.md|./docs/product-scope.md|./README.md) continue ;; esac   # the project's own files
    # Since 1.3.0 the handoff is the project's own text too.
    case "$v$f" in 1.[3-9]*./context/SESSION-HANDOFF.md) is "$(cat "$tmp/w-$v/$f")" "$(cat "$tmp/p-$v/$f")" 'the handoff'; continue ;; esac
    # PROJECT_STATUS.md is the project's own, so it keeps the bootstrap's old number.
    sed -e 's/20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]/DAY/g' -e 's/^| DO-FND-01 |.*/BOOTSTRAP/' -e 's/DO-FND-01/T-001/' "$tmp/want/$f" > "$tmp/x"
    sed -e 's/20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]/DAY/g' -e 's/^| DO-FND-01 |.*/BOOTSTRAP/' "$tmp/w-$v/$f" | cmp -s - "$tmp/x" || fail "$v: $f differs from a new project"
    [ ! -x "$tmp/want/$f" ] || [ -x "$tmp/w-$v/$f" ] || [ "$v" != 1.0.0 ] || case "$f" in *next-task.sh|*archive.sh|*task-reminder.sh) fail "$f is not executable" ;; esac
  done < <(cd "$tmp/want" && find . -type f)
  (cd "$tmp/w-$v" && bash scripts/check-context.sh >/dev/null) || fail "check-context after updating from $v"
  save "$tmp/w-$v" update
  has "$(update plan "$tmp/w-$v" --base HEAD)" 'up to date'
  is "$(git -C "$tmp/w-$v" rev-parse --abbrev-ref '@{upstream}' 2>/dev/null || echo none)" none 'the branch must not track main'
done
apply "$tmp/p-1.1.0" "$tmp/again"; is "$rc" 1 'second update'; has "$out" "chore/project-kit-$now already exists"
[ ! -e "$tmp/again" ] || fail 'a refused update left a worktree'

# An edit at the top of every kit file survives, and the kit's changes arrive too.
# (Not the slice plan: 1.8.0 changed its first line, so an edit right above it is a real conflict.)
old 1.1.0 "$tmp/e" Demo; cd "$tmp/e"
git ls-files | grep -vE '^(\.claude/settings\.json|docs/tracker\.md|docs/templates/slice-plan\.md|context/)' | while IFS= read -r f; do { echo '# my own line'; cat "$f"; } > "$tmp/x"; cp "$tmp/x" "$f"; done
"$py" - <<'PY'
import json
p = ".claude/settings.json"; s = json.load(open(p))
s["permissions"]["allow"] = ["Bash(mine:*)"] + [x for x in s["permissions"]["allow"] if x != "Bash(rg:*)"]
s["permissions"]["deny"].append("Read(./private/**)"); s["permissions"]["defaultMode"] = "default"; s["model"] = "opus"; s["env"] = {"MINE": "1"}
json.dump(s, open(p, "w"), indent=4)
PY
push . edits
apply "$tmp/e" "$tmp/we"; is "$rc" 0 "edits: $out"
git ls-files | grep -vE '^(\.claude/settings\.json|docs/tracker\.md|docs/templates/slice-plan\.md|context/)' | while IFS= read -r f; do
  is "$(head -n 1 "$tmp/we/$f")" '# my own line' "the edit in $f"
  sed 1d "$tmp/we/$f" > "$tmp/x"
  case "$f" in README.md|PROJECT_STATUS.md|docs/product-scope.md|docs/architecture.md|docs/roadmap.md|docs/decision-register.md) cmp -s "$tmp/we/$f" "$f" || fail "$f is the project's own" ;;
    .gitignore) cmp -s "$tmp/x" "$kit/template/gitignore" || fail "$f" ;;
    *) sed 's/{{PROJECT_NAME}}/Demo/' "$kit/template/$f" | cmp -s - "$tmp/x" || fail "$f lacks the kit's changes" ;; esac
done
"$py" - "$tmp/we/.claude/settings.json" <<'PY'
import json, sys
text = open(sys.argv[1]).read(); s = json.loads(text); p = s["permissions"]
assert p["allow"][0] == "Bash(mine:*)" and "Bash(bash scripts/next-task.sh:*)" in p["allow"], p["allow"]
assert "Bash(rg:*)" not in p["allow"] and "Read(./private/**)" in p["deny"] and "Bash(rm -rf:*)" in p["deny"], p
assert p["defaultMode"] == "default" and s["model"] == "opus" and "UserPromptSubmit" in s["hooks"], s
assert s["env"] == {"MINE": "1", "CLAUDE_CODE_AUTO_COMPACT_WINDOW": "200000"}, s["env"]
assert len(p["allow"]) == len(set(p["allow"])) and '\n    "' in text, "duplicates or indentation"
PY

# Conflict, own file in the kit's place, deleted file, symlink, dirty folder, unpushed work, open branch.
old 1.1.0 "$tmp/c" Demo; cd "$tmp/c"
sed 's/^3\. Reply in about 10 lines.*/3. Reply in 3 lines./' AGENTS.md > "$tmp/x" && cp "$tmp/x" AGENTS.md
echo 'echo mine' > scripts/archive.sh; git rm -q docs/process/decisions.md
mv CLAUDE.md docs/claude.md; ln -s docs/claude.md CLAUDE.md
push . edits
git switch -qc feat/T-007-open; echo x > x.txt; save . wip; echo dirty >> PROJECT_STATUS.md; echo new > untracked.txt
before="$(git status --porcelain; git log -1 --format=%H; cat PROJECT_STATUS.md)"
rc=0; out="$(update plan .)" || rc=$?; is "$rc" 3 'plan with conflicts'
has "$out" 'AGENTS.md: 1 place marked'; has "$out" 'scripts/archive.sh: the project has its own file here'
has "$out" "CLAUDE.md: it's a symlink"; has "$out" 'deleted by the project, not added back (1):'; has "$out" 'feat/T-007-open'
apply "$tmp/c" "$tmp/wc"; is "$rc" 3 'apply with conflicts'
has "$(cat "$tmp/wc/AGENTS.md")" '<<<<<<< this project'; has "$(cat "$tmp/wc/AGENTS.md")" '3. Reply in 3 lines.'
is "$(cat "$tmp/wc/scripts/archive.sh")" 'echo mine' 'own file'; [ -L "$tmp/wc/CLAUDE.md" ] && [ ! -e "$tmp/wc/docs/process/decisions.md" ] || fail 'symlink or deleted file'
is "$(git status --porcelain; git log -1 --format=%H; cat PROJECT_STATUS.md)" "$before" 'the project folder is untouched'
[ ! -e "$tmp/wc/x.txt" ] || fail 'the update must start from main'

# The tracker: columns, extra columns, escaped pipes, statuses, done tasks, pin, how-to text.
old 1.1.0 "$tmp/t" Demo; cd "$tmp/t"; mkdir -p docs/phases
sed '/^## Active/,$d' docs/tracker.md > "$tmp/x"
cat >> "$tmp/x" <<'MD'
Our own rule: ask Sam first.

## Active

| ID | Item | Type | Pri | Status | Who | Link | Notes | Cost |
|---|:---|---|---|---|---|---|---|---|
| T-001 | A \| b | feat | P1 | planned | AI | [x](a.md) | keep \| this | 5 |
| **T-002** | Shipped | feat | P1 | done | AI | #12 | all good | 6 |
| T-003 | Later | feat | P2 | Parked for Q3 | Both | | | |
| T-004 | Short | fix | P0 | in progress
| T-005 | Also shipped | fix | P2 | **done** (2026-12-01, by Sam) | AI | | | |

### Later phase

| ID | Item | Status |
|---|---|---|
| T-006 | Other table | todo |

## Inbox / ideas

| ID | Idea | Raised (date, by) | Notes |
|---|---|---|---|
| T-090 | an idea | planned | |

## Done

| ID | Item | Done (date) | PR / SHA |
|---|---|---|---|
| T-000 | First | 2026-01-01 | #1 |
MD
cp "$tmp/x" docs/tracker.md; echo '# Plan' > docs/phases/T-002-plan.md
printf '\n### 2026-12-04: work (ci)\nSee [plan](../docs/phases/T-002-plan.md), [rules](working-rules.md#r) and [web](https://example.com/a).\n' >> context/SESSION-HANDOFF.md
GIT_AUTHOR_DATE='2026-12-04T23:30:00 +0200' push . tracker
rc=0; out="$(update plan .)" || rc=$?; is "$rc" 3 'unknown statuses'
has "$out" 'NEEDS AN ANSWER: the tracker has a status the kit doesn'"'"'t know: "planned" (T-001)'; has "$out" '"Parked for Q3" (T-003)'
has "$out" 'T-002 is done: moves to Done, dated 2026-12-04'
refs="$(git for-each-ref)"; apply "$tmp/t" "$tmp/wt"; is "$rc" 3 'apply with open questions'
[ ! -e "$tmp/wt" ] && [ "$(git for-each-ref)" = "$refs" ] || fail 'open questions must stop before anything is made'
apply "$tmp/t" "$tmp/wt" --status planned=todo --status 'parked for q3=blocked'; is "$rc" 0 "tracker: $out"
got="$(cat "$tmp/wt/docs/tracker.md")"
has "$got" '| ID | Item | Type | Pri | Urgency | Due | Status | Who | Needs | Branch | Link | Notes | Cost |'
has "$got" '|---|:---|---|---|---|---|---|---|---|---|---|---|---|'
has "$got" '| T-001 | A \| b | feat | P1 | | | todo | AI | | | [x](a.md) | keep \| this | 5 |'
has "$got" '| T-003 | Later | feat | P2 | | | blocked (was: Parked for Q3) | Both | | | | | |'
has "$got" '| T-004 | Short | fix | P0 | | | in progress | | | | | | |'
has "$got" '| T-090 | an idea | planned | |'; has "$got" '**Pin:** _none_'
[[ "$got" == *$'Our own rule: ask Sam first.\n\n## Project code and areas\n\n**Project code:** DEM'* ]] || fail 'the areas section'; has "$got" '- **Urgency:**'
has "$got" '| **T-002** | Shipped | 2026-12-04 | #12 · [plan](archive/T-002-plan.md) · all good |'
has "$got" '| T-005 | Also shipped | 2026-12-01 | by Sam |'
is "$(grep -c 'T-006 | Other table' <<<"$got")" 1 'second table'
[ -f "$tmp/wt/docs/archive/T-002-plan.md" ] || fail 'the finished plan is archived'
is "$(bash "$tmp/wt/scripts/next-task.sh" --tsv 2>/dev/null | awk -F'\t' '$1 ~ /^[0-9]/ { printf "%s ", $2 }')" 'T-004 T-001 T-006 ' 'ranking after the update'
got="$(cat "$tmp/wt/docs/archive/"*-handoff.md)"
has "$got" '### 2026-12-04: work (ci)'; has "$got" '[plan](T-002-plan.md), [rules](../../context/working-rules.md#r) and [web](https://example.com/a)'
cmp -s context/SESSION-HANDOFF.md <(sed 's,docs/archive/T-002,docs/phases/T-002,' "$tmp/wt/context/SESSION-HANDOFF.md") || fail 'the handoff itself waits for the assistant'
has "$out" 'rewrite context/SESSION-HANDOFF.md'
(cd "$tmp/wt" && bash scripts/check-context.sh >/dev/null) || fail 'check-context after converting the tracker'

# A recorded version: only the changes since that version are merged; a newer one stops.
sed 's/^version: .*/version: 1.3.0/' "$tmp/new/.project-kit" > "$tmp/x"; cp "$tmp/x" "$tmp/new/.project-kit"
echo 'my rule' >> "$tmp/new/AGENTS.md"; save "$tmp/new" stamp
has "$(update plan "$tmp/new")" 'kit version: 1.3.0, installed'
# No remote: a local branch, from main.
apply "$tmp/new" "$tmp/wn"; is "$rc" 0 "no remote: $out"; has "$out" 'there is no remote'
is "$(tail -n 1 "$tmp/wn/AGENTS.md")" 'my rule' 'edit kept'; has "$(cat "$tmp/wn/.project-kit")" "version: $now"
sed 's/^version: .*/version: 99.0.0/' "$tmp/x" > "$tmp/new/.project-kit"; save "$tmp/new" newer
rc=0; out="$(update plan "$tmp/new")" || rc=$?; is "$rc" 1 'newer than the plugin'; has "$out" 'update the plugin first'

# What it refuses: no git, not on the kit, an unrecognised layout, a missing folder.
mkdir "$tmp/plain" "$tmp/other" "$tmp/odd" "$tmp/odd/context"; echo x > "$tmp/other/a"; git -C "$tmp/other" init -qb main; save "$tmp/other" a
echo x > "$tmp/odd/AGENTS.md"; echo x > "$tmp/odd/context/SESSION-HANDOFF.md"; git -C "$tmp/odd" init -qb main; save "$tmp/odd" a
rc=0; out="$(update plan "$tmp/plain" "$tmp/other" "$tmp/odd" "$tmp/missing" "$tmp/p-1.0.0" 2>&1)" || rc=$?; is "$rc" 1 'refusals'
has "$out" 'not a git repository'; has "$out" 'not on the kit'; has "$out" "don't look like any release"; has "$out" 'missing on this machine'
has "$out" 'kit version: 1.0.0'   # one bad project doesn't stop the rest
rc=0; update plan "$tmp/missing" "$tmp/c" >/dev/null || rc=$?; is "$rc" 1 "a stopped project decides the exit code"

# The edition from before 1.0.0 shares some files, but isn't taken for a release.
old 1.0.0 "$tmp/pre" Demo; cd "$tmp/pre"
for f in AGENTS.md CLAUDE.md .claude/commands/*.md docs/process/*.md .claude/hooks/*.sh scripts/*.sh; do echo other > "$f"; done; push . other
rc=0; out="$(update plan . 2>&1)" || rc=$?; is "$rc" 1 'an older edition'; has "$out" "don't look like any release"

# A kit project in a subfolder, and one whose path has spaces and brackets, through the registry.
mkdir -p "$tmp/mono"; git -C "$tmp/mono" init -qb main; cp -R "$tmp/e" "$tmp/mono/[1] sub"; mv "$tmp/mono/[1] sub/.git" "$tmp/unused"; save "$tmp/mono" sub
apply "$tmp/mono/[1] sub" "$tmp/wm"; is "$rc" 0 "subfolder: $out"
[ -f "$tmp/wm/[1] sub/scripts/next-task.sh" ] && [ ! -e "$tmp/wm/scripts" ] || fail 'subfolder paths'
bash "$kit/registry.sh" add Mono "$tmp/mono/[1] sub" - x >/dev/null; bash "$kit/registry.sh" add Want "$tmp/want" - x >/dev/null
rc=0; out="$(update plan --all)" || rc=$?; has "$out" "($tmp/mono/[1] sub)"; has "$out" 'needs the owner: a ranking session, and new task IDs (suggested project code: DEM)'
out="$(bash "$kit/registry.sh" status)"; has "$out" "kit: from before 1.4.0 ($now is installed"; has "$out" "kit: $now"

# Tasks move to Done with the kit's archive.sh, never with a script of the project's own.
old 1.1.0 "$tmp/o" Demo; cd "$tmp/o"
echo 'touch "$(dirname "$0")/../RAN"' > scripts/archive.sh
sed 's/| todo | Both |/| done | Both |/' docs/tracker.md > "$tmp/x"; cp "$tmp/x" docs/tracker.md; push . own
apply "$tmp/o" "$tmp/wo"; is "$rc" 3 'own archive.sh'; [ ! -e "$tmp/wo/RAN" ] || fail "the project's own script ran"
has "$(sed -n '/^## Done/,$p' "$tmp/wo/docs/tracker.md")" '| T-001 | Bootstrap'
is "$(ls -A "$tmp/wo/scripts" | tr '\n' ' ')" 'archive.sh check-context.sh next-task.sh ' 'no leftover script'

# A done task whose note asks for more proof than it has stays where it is, and the update says so.
old 1.3.0 "$tmp/v" Demo; cd "$tmp/v"
sed 's/| todo | Both |/| done | Both |/' docs/tracker.md > "$tmp/x"; cp "$tmp/x" docs/tracker.md
echo '- **Proof needed:** tested' > docs/tasks/T-001.md; push . unproven
apply "$tmp/v" "$tmp/wv"; is "$rc" 3 'unproven task'; has "$out" 'T-001 was not moved to Done: archive: T-001 is not proven yet'
[ -f "$tmp/wv/docs/tasks/T-001.md" ] || fail 'the unproven note stays open'

# An old project that only got the new files (scaffold.sh run again) is still an old one.
old 1.1.0 "$tmp/h" Demo; cd "$tmp/h"; printf '\n### 2026-12-04: work (ci)\n' >> context/SESSION-HANDOFF.md
has "$(bash "$kit/scaffold.sh" . Demo)" 'use the update-project skill'; [ ! -e .project-kit ] || fail 'half an update must not be stamped'
push . half; out="$(update plan .)"; has "$out" 'kit version: 1.1.0'; has "$out" 'docs/archive/2026-12-03-handoff.md'
old 1.3.0 "$tmp/n" Demo; cd "$tmp/n"; echo '- more' >> context/SESSION-HANDOFF.md; push . more
hasnt "$(update plan . --from 1.3)" 'handoff'

# Odd trackers: no ID heading, a task listed twice, bytes that aren't UTF-8.
old 1.1.0 "$tmp/k" Demo; cd "$tmp/k"
sed '/^## Active/,$d' docs/tracker.md > "$tmp/x"
printf '## Active\n\n| # | Item | Status |\n|---|---|---|\n| T-001 | caf\351 | done |\n| T-002 | b | planned |\n| T-003 | c | done |\n| T-003 | c again | planned |\n\n## Done\n\n| ID | Item | Done (date) | PR / SHA |\n|---|---|---|---|\n' >> "$tmp/x"
cp "$tmp/x" docs/tracker.md; push . odd
apply "$tmp/k" "$tmp/wk" --status planned=todo; is "$rc" 0 "odd tracker: $out"; has "$out" 'T-003 is under Active more than once'
LC_ALL=C grep -q "^| T-001 | caf"$'\351'" | " "$tmp/wk/docs/tracker.md" || fail 'bytes that are not UTF-8 stay'
LC_ALL=C grep -q '^| T-002 | b .*| todo |' "$tmp/wk/docs/tracker.md" || fail 'status without an ID heading'
is "$(LC_ALL=C grep '^| T-003 | c' "$tmp/wk/docs/tracker.md" | grep -cE '\| (done|planned) \|')" 2 'a task listed twice is left alone'

# Rules that ask or refuse are never dropped from an edited settings.json.
PYTHONDONTWRITEBYTECODE=1 "$py" - "$root/skills/update-project" <<'PY'
import sys; sys.path.insert(0, sys.argv[1])
from update import merge_json, vkey
base = {"permissions": {"allow": ["a"], "ask": ["q"], "deny": ["x", "y"]}, "k": 1}
kit = {"permissions": {"allow": [], "deny": ["y", "z"]}, "k": 1}
for ours in (dict(base, k=2), {"permissions": dict(base["permissions"], allow=["a", "b"]), "k": 1}):
    got, clashes = merge_json(ours, base, kit)
    p = got["permissions"]
    assert p["ask"] == ["q"] and sorted(p["deny"]) == ["x", "y", "z"] and "a" not in p["allow"] and not clashes, got
assert vkey("1.3") == vkey("1.3.0")
PY

# Edited files with Windows line endings keep them.
old 1.1.0 "$tmp/w" Demo; cd "$tmp/w"; printf '* -text\n' > .gitattributes; sed 's/| Bootstrap session/| My bootstrap session/' docs/tracker.md > "$tmp/x"; cp "$tmp/x" docs/tracker.md
for f in AGENTS.md docs/tracker.md; do { sed 's/$/\r/' "$f"; [ $f != AGENTS.md ] || printf 'mine\r\n'; } > "$tmp/x"; cp "$tmp/x" "$f"; done; push . crlf
apply "$tmp/w" "$tmp/ww"; is "$rc" 0 "CRLF: $out"
for f in AGENTS.md docs/tracker.md; do is "$(grep -vc $'\r$' "$tmp/ww/$f" || true)" 0 "CRLF in $f"; done

# New task IDs: a preview changes nothing; then the rows keep their order, and links still work.
old 1.6.0 "$tmp/r" 'Re Name'; cd "$tmp/r"
"$py" - <<'PY'
p = "docs/tracker.md"; s = open(p).read(); head, rest = s.split("## Active", 1)
rows = """| T-002 | Second, a title that says a lot more than it needs to | feat | P1 | | | todo | AI | T-001 | `feat/T-002-x` | [plan](phases/T-002-plan.md) | see T-001 |
| T-001 | First | feat | P1 | | | todo | AI | | | | |
| T-003 | Left alone | feat | P2 | | | todo | AI | T-0010, D-001 | | | |
"""
at = rest.index("| T-001 |"); end = rest.index("\n", at) + 1
open(p, "w").write(head + "## Active" + rest[:at] + rows + rest[end:])
open("docs/tasks/T-002.md", "w").write("# T-002 after T-001, branch feat/T-002-x, [tracker](../tracker.md)\n")
open("docs/phases/T-002-plan.md", "w").write("[note](../tasks/T-002.md) `docs/tasks/T-002.md`\n")
open("context/gotchas.md", "a").write("\nT-002 taught us this, see [note](../docs/tasks/T-002.md).\n")
PY
push . tasks; apply "$tmp/r" "$tmp/wr"; is "$rc" 0 "before renaming: $out"; has "$out" 'hold the ranking session'; has "$out" 'project code: RN'
cd "$tmp/wr"; save . update
renames() { rc=0; out="$(update rename . --map "$tmp/map" "$@" 2>&1)" || rc=$?; }
has "$(cat docs/tracker.md)" '**Project code:** RN'
sed 's/^| FND |.*/&@| ABC | Another |/' docs/tracker.md | tr '@' '\n' > "$tmp/x"; cp "$tmp/x" docs/tracker.md; save . areas
refuses() { printf "$1" > "$tmp/map"; renames --write; is "$rc" 1 "map $1"; has "$out" "$2"; is "$(git status --porcelain)" '' 'a refused rename changes nothing'; }
refuses 'T-002\tRN-ZZ-01\n' 'add the area ZZ'; refuses 'T-002\tXX-ABC-01\n' "doesn't start with the tracker's project code"
refuses 'T-002\tRN-ABC-01\nT-001\tRN-ABC-01\n' 'two tasks would become'; refuses 'T-077\tRN-ABC-01\n' 'not in a table of the tracker: T-077'
refuses 'T-002 RN-ABC-01\n' 'line 1 of the map'
printf 'T-001\tRN-FND-01\nT-002\tRN-ABC-01\tSecond\n' > "$tmp/map"
renames; is "$rc" 0 "preview: $out"; has "$out" 'Preview only'; has "$out" 'not in the map, so unchanged: T-003'; is "$(git status --porcelain)" '' 'a preview changes nothing'
renames --write; is "$rc" 0 "rename: $out"; got="$(cat docs/tracker.md)"
has "$got" '| RN-ABC-01 (was T-002) | Second | feat | P1 | | | todo | AI | RN-FND-01 | `feat/T-002-x` | [plan](phases/RN-ABC-01-plan.md) | Second, a title that says a lot more than it needs to. see RN-FND-01 |'
has "$got" '| T-0010, D-001 |'
is "$(grep -oE '^\| (RN-[A-Z]+-[0-9]+|T-[0-9]+)' docs/tracker.md | tr -d '|\n')" ' RN-ABC-01 RN-FND-01 T-003' 'the rows keep their order'
is "$(cat docs/tasks/RN-ABC-01.md)" '# RN-ABC-01 after RN-FND-01, branch feat/T-002-x, [tracker](../tracker.md)' 'the note'
is "$(cat docs/phases/RN-ABC-01-plan.md)" '[note](../tasks/RN-ABC-01.md) `docs/tasks/RN-ABC-01.md`' 'the plan'
has "$(tail -n 1 context/gotchas.md)" 'T-002 taught us this, see [note](../docs/tasks/RN-ABC-01.md).'
bash scripts/check-context.sh >/dev/null || fail 'check-context after renaming'
has "$(bash scripts/next-task.sh T-001)" 'RN-FND-01'
# A chosen code, and one that another project has.
cd "$tmp/r"; apply "$tmp/r" "$tmp/wr2" --code 'x'; is "$rc" 1 'a bad code'; has "$out" 'capital letters'
bash "$kit/scaffold.sh" "$tmp/code" Taken TKN >/dev/null; bash "$kit/registry.sh" add Taken "$tmp/code" - x >/dev/null
rc=0; out="$(update plan . --code TKN 2>&1)" || rc=$?; is "$rc" 1 'a code in use'; has "$out" 'TKN is already used by'
# An update that isn't merged yet has taken its code: in its worktree, and then on its branch.
old 1.6.0 "$tmp/q1" Quartz; bash "$kit/registry.sh" add Quartz "$tmp/q1" - x >/dev/null; apply "$tmp/q1" "$tmp/wq"; has "$out" 'project code: QUA'
is "$(bash "$kit/project-code.sh" suggest Quarry)" QUAR 'a code in a worktree'
save "$tmp/wq" update; git -C "$tmp/q1" worktree remove "$tmp/wq"; is "$(bash "$kit/project-code.sh" suggest Quarry)" QUAR 'a code on an update branch'

is "$(cd "$kit/template" && find . -type f -exec cksum {} + | sort)" "$template" "the plugin's template is untouched"
echo "update: all good"
