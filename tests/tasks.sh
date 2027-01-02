#!/usr/bin/env bash
# Tests the ranking, archiving, the tracker and size checks, and the task hooks, in a
# scaffolded project. smoke.sh runs this. TEST_AWK=/path/to/awk uses another awk.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
if [ -n "${TEST_AWK:-}" ]; then
  mkdir "$tmp/awk"; ln -s "$TEST_AWK" "$tmp/awk/awk"; export PATH="$tmp/awk:$PATH"
fi
export PROJECT_KIT_REGISTRY="$tmp/reg.md"   # never this machine's own
bash "$root/skills/new-project/scaffold.sh" "$tmp/p" Demo >/dev/null
cd "$tmp/p"
export GIT_AUTHOR_NAME=ci GIT_AUTHOR_EMAIL=ci@example.com GIT_COMMITTER_NAME=ci GIT_COMMITTER_EMAIL=ci@example.com
git init -qb main && git add -A && git commit -qm init

fail() { echo "tasks: $*" >&2; exit 1; }
has() { grep -qF -- "$2" <<<"$1" || fail "expected '$2' in: $1"; }
hasnt() { ! grep -qF -- "$2" <<<"$1" || fail "did not expect '$2' in: $1"; }
# Kills a hung script after 20 seconds (macOS has no timeout command).
limit() { "$@" & local pid=$! rc=0; { sleep 20; kill "$pid"; } >/dev/null 2>&1 & local dog=$!; wait "$pid" || rc=$?; kill "$dog" 2>/dev/null || true; return $rc; }
next() { bash scripts/next-task.sh --today 2026-06-10 --machine 'devbox|linux' "$@"; }
order() { next --tsv 2>/dev/null | awk -F'\t' '$1 ~ /^[0-9]+$/ { printf "%s%s", (n++ ? " " : ""), $2 }'; }
state() { next --tsv 2>/dev/null | awk -F'\t' -v t="$1" '$2 == t { print $3 }'; }
is() { [ "$1" = "$2" ] || fail "$3: expected '$2', got '$1'"; }
# tracker <pin> <rows>: writes the Active table; the Done table holds T-090.
tracker() {
  printf '# Tracker\n\n## Active\n\n**Pin:** %s\n\n| ID | Item | Type | Pri | Urgency | Due | Status | Who | Needs | Branch | Link | Notes |\n|---|---|---|---|---|---|---|---|---|---|---|---|\n%s\n\n## Inbox / ideas\n\n| ID | Idea |\n|---|---|\n| T-095 | an idea, not a task |\n\n## Done\n\n| ID | Item | Done (date) | PR / SHA |\n|---|---|---|---|\n| T-090 | Old | 2026-01-01 | #1 |\n' "$1" "$2" > docs/tracker.md
}

# A new project starts with the bootstrap.
has "$(next --brief)" 'Next: DEM-FND-01 Bootstrap session'

# Score order: P1 now 45 > P0 40 > P1 soon 35 > P1 30 > P2 20 > P3 10.
tracker _none_ '| T-001 | a | feat | P3 | | | todo | AI | | | | |
| T-002 | b | feat | P2 | whenever | | todo | AI | | | | |
| T-003 | c | feat | P1 | | | todo | AI | | | | |
| T-004 | d | feat | P1 | soon | | todo | AI | | | | |
| T-005 | e | feat | P0 | | | todo | AI | | | | |
| T-006 | f | feat | P1 | now | | todo | AI | | | | |'
is "$(order)" 'T-006 T-005 T-004 T-003 T-002 T-001' 'score order'
out="$(next)"
has "$out" 'Next: T-006 f'; has "$out" '45 = P1 (30) + now (15) + unblocks 0 (0)'
has "$out" 'ahead of T-005 because: score 45 against 40'; has "$out" 'Runner-up: T-005 e'; has "$out" '3 more can start'

# Due dates raise urgency (3 days or past = now, 14 = soon) and never lower it.
tracker _none_ '| T-001 | past | feat | P2 | | 2026-06-01 | todo | AI | | | | |
| T-002 | 3 days | feat | P2 | | 2026-06-13 | todo | AI | | | | |
| T-003 | 4 days | feat | P2 | | 2026-06-14 | todo | AI | | | | |
| T-004 | 14 days | feat | P2 | | 2026-06-24 | todo | AI | | | | |
| T-005 | 15 days | feat | P2 | | 2026-06-25 | todo | AI | | | | |
| T-006 | far, but now | feat | P2 | now | 2027-06-25 | todo | AI | | | | |'
is "$(next --tsv | cut -f2,4,6 | tail -n +2 | tr '\t\n' ': ')" 'T-001:35:now T-002:35:now T-006:35:now T-003:25:soon T-004:25:soon T-005:20:whenever ' 'due dates'

# Unblocking: +2 per open task, at most 6. Ties: unblocks most, earliest due, listed first.
tracker _none_ '| T-010 | plain | feat | P1 | | | todo | AI | | | | |
| T-009 | plain, listed later | feat | P1 | | | todo | AI | | | | |
| T-011 | due | feat | P1 | | 2026-12-01 | todo | AI | | | | |
| T-012 | due earlier | feat | P1 | | 2026-11-01 | todo | AI | | | | |
| T-020 | frees 4 | feat | P2 | | | todo | AI | | | | |
| T-021 | w | feat | P3 | | | todo | AI | T-020 | | | |
| T-022 | w | feat | P3 | | | todo | AI | T-020, T-020 | | | |
| T-023 | w | feat | P3 | | | todo | AI | [T-020](x.md) | | | |
| T-024 | w | feat | P3 | | | todo | AI | T-020; T-090 | | | |
| T-030 | frees 3 | feat | P2 | | 2026-10-01 | todo | AI | | | | |
| T-031 | w | feat | P3 | | | todo | AI | T-030 | | | |
| T-032 | w | feat | P3 | | | todo | AI | T-030 | | | |
| T-033 | w | feat | P3 | | | todo | AI | T-030 | | | |'
is "$(order)" 'T-012 T-011 T-010 T-009 T-020 T-030' 'tie-breaks'
is "$(next --tsv | awk -F'\t' '$2 == "T-020" || $2 == "T-030" { printf "%s/%s ", $4, $8 }')" '26/4 26/3 ' 'unblock points stop at 6'
has "$(next)" 'ahead of T-011 because: same score, but it is due first (2026-11-01)'

# Everything that can't start, with its reason. Nothing else is ranked.
cat > docs/decision-register.md <<'MD'
| ID | Decision | Status |
|---|---|---|
| D-001 | x | Accepted |
| D-002 | y | **Proposed** |
| D-003 | z | Amended 2026-01-01 |
MD
git branch feat/T-007-elsewhere
tracker _none_ '| T-001 | ok | feat | P3 | | | todo | Both | T-090, D-001, D-003, from 2026-06-10, machine: Linux | | | |
| T-002 | blocked | feat | P0 | | | blocked (on a client) | AI | | | | |
| T-003 | needs task | feat | P0 | | | todo | AI | T-001 | | | |
| T-004 | needs decision | feat | P0 | | | todo | AI | D-002 | | | |
| T-005 | needs unknown | feat | P0 | | | todo | AI | T-777 | | | |
| T-006 | column claim | feat | P0 | | | in progress | AI | | `feat/other` | | |
| T-007 | git claim | feat | P0 | | | todo | AI | | | | |
| T-008 | review | feat | P0 | | | review | AI | | | | |
| T-009 | owner test | feat | P0 | | | owner-test | AI | | | | |
| T-010 | owner | feat | P0 | | | todo | Owner | | | | |
| T-011 | later | feat | P0 | | | todo | AI | from 2026-06-11 | | | |
| T-012 | machine | feat | P0 | | | todo | AI | machine: macos | | | |
| T-013 | free text | feat | P0 | | | todo | AI | an API key | | | |
| T-014 | odd status | feat | P0 | | | paused | AI | | | | |
| T-015 | pipe \| in [a link](x.md) | feat | P0 | | | todo | Owner | | | | |'
is "$(order)" 'T-001' 'exclusions'
out="$(next)"
has "$out" 'Next: T-001 ok [needs you too]'
has "$out" 'T-002 blocked: marked blocked (on a client)'; has "$out" 'T-003 needs task: needs T-001'
has "$out" 'needs D-002 (proposed)'; has "$out" 'needs T-777, which is not in the tracker'
has "$out" 'claimed by branch feat/other (not in this clone)'; has "$out" 'T-007 git claim: claimed by branch feat/T-007-elsewhere'
has "$out" 'in review'; has "$out" 'waiting for the owner to test it'; has "$out" 'only the owner can do it'
has "$out" 'starts from 2026-06-11'; has "$out" 'needs machine macos'; has "$out" 'needs an API key'
has "$out" 'unknown status: paused'; has "$out" 'T-015 pipe | in a link:'; hasnt "$out" 'T-095'
is "$(state T-006) $(state T-008) $(state T-011) $(state T-012) $(state T-014)" 'claimed waiting-owner not-yet other-machine unknown-status' 'states'
next --tsv | awk -F'\t' 'NF != 16 { exit 1 }' || fail 'every TSV line has 16 fields'

# Asking for one task: 0 can start, 3 can't, 1 no such task.
next T-001 >/dev/null
rc=0; out="$(next T-003)" || rc=$?; is "$rc" 3 'exit code for a task that cannot start'; has "$out" 'cannot start: needs T-001'
has "$(next T-007)" 'can be resumed on its branch, feat/T-007-elsewhere'
rc=0; next T-090 >/dev/null || rc=$?; is "$rc" 1 'exit code for a done task'

# Pin: on top, but not when it can't start, and a stale pin is reported.
rows='| T-001 | a | feat | P0 | now | | todo | AI | | | | |
| T-002 | b | feat | P3 | | | todo | AI | | | | |
| T-003 | c | feat | P3 | | | blocked | AI | T-090 | | | |'
tracker T-002 "$rows"; is "$(order)" 'T-002 T-001' 'pin'; has "$(next)" 'because: it is pinned'
tracker '`T-003`' "$rows"; is "$(order)" 'T-001 T-002' 'a blocked pin'
out="$(next)"; has "$out" 'the pinned task T-003 cannot start: marked blocked'; has "$out" 'T-003 is marked blocked, but everything under Needs is met'
tracker T-090 "$rows"; has "$(next)" 'the pinned task T-090 is done'

# The branch you're on is your own claim, and comes before the pin.
tracker T-001 "$rows"
git switch -qc feat/T-002-mine
is "$(order)" 'T-002 T-001' 'own branch'; has "$(next)" 'because: you are on its branch'
out="$(CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/task-reminder.sh)"
has "$out" 'Current task: T-002 (branch feat/T-002-mine)'; is "$(wc -l <<<"$out" | tr -d ' ')" 1 'one-line reminder'
git switch -q main
is "$(CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/task-reminder.sh)" '' 'no reminder off a task branch'
has "$(CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/session-start.sh)" 'Next: T-001 a'

git branch -q -D feat/T-002-mine feat/T-007-elsewhere

# Nothing can start; no open tasks; no git.
tracker _none_ '| T-001 | a | feat | P0 | | | review | AI | | | | |'; has "$(next)" 'Nothing can start now.'
tracker _none_ ''; has "$(next)" 'No open tasks'
mkdir -p "$tmp/plain/docs"; tracker _none_ "$rows"; cp docs/tracker.md "$tmp/plain/docs/"
has "$(next --root "$tmp/plain" --brief)" 'Next: T-001 a'

# A tracker without the new columns still ranks (missing urgency = whenever).
cat > docs/tracker.md <<'MD'
## Active

| ID | Item | Type | Pri | Status | Who | Link | Notes |
|---|---|---|---|---|---|---|---|
| T-001 | a | feat | P2 | todo | AI | | |
| **T-002** | b | feat | P1 | in progress | AI | | |
| T-003 | c | feat | P0 | blocked | AI | | |
| T-004 | d | feat | | todo | AI | | |

## Done
MD
is "$(order)" 'T-002 T-001 T-004' 'old tracker'
has "$(next)" 'T-004 has no priority; counted as P3'

# IDs by area: steps, old numbers, branches, and the order the owner agreed.
areas() {
  tracker "$1" "$2"
  { printf '**Project code:** APP\n\n**Ranking agreed:** %s\n\n| Code | Area |\n|---|---|\n| PAY | Payments |\n| UI | Interface |\n\n' "${3:-2026-06-01}"; cat docs/tracker.md; } > "$tmp/t"; cp "$tmp/t" docs/tracker.md
}
areas _none_ '| APP-UI-09 | listed first | feat | P1 | | | todo | AI | | | | |
| APP-PAY-02 (was T-012) | listed second | feat | P1 | | | todo | AI | | | | |
| APP-PAY-01 | milestone | feat | P0 | | | todo | AI | | | | |
| APP-PAY-01.1 | step one | feat | P1 | | | todo | AI | | | | |
| APP-PAY-01.2b | step two | feat | P1 | | | todo | AI | APP-PAY-01.1 | | | |
| APP-UI-10 | needs the old number | feat | P2 | | | todo | AI | T-012 | | | |'
# The step frees the next step and its milestone, so it scores 34 against 32.
is "$(order)" 'APP-PAY-01.1 APP-PAY-02 APP-UI-09' 'IDs by area'
out="$(next)"; has "$out" 'APP-PAY-01 milestone: has open steps: APP-PAY-01.1, APP-PAY-01.2b'; has "$out" 'needs APP-PAY-02'
has "$out" 'frees 1 right away'
is "$(next --check)" '' 'nothing to report about good IDs'
has "$(next T-012)" 'APP-PAY-02 listed second'; has "$(next app-pay-02)" 'APP-PAY-02 listed second'
# Old and new branch names both claim the task.
for b in feat/T-012-old-name T-012/first-part feat/t-012-small feat/app-pay-02-small feat/APP-PAY-02/api; do
  git branch "$b"; has "$(next APP-PAY-02 || true)" "$b"; git branch -qD "$b"
done
git switch -qc feat/APP-PAY-01.1-first-step; has "$(next)" 'Next: APP-PAY-01.1 step one'
has "$(CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/task-reminder.sh)" 'Current task: APP-PAY-01.1 (branch feat/APP-PAY-01.1-first-step)'
git switch -q main; git branch -qD feat/APP-PAY-01.1-first-step
for b in feat/app-ui-09-small feat/APP-UI-09/api; do
  git switch -qc "$b"; has "$(CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/task-reminder.sh)" 'Current task: APP-UI-09'; git switch -q main; git branch -qD "$b"
done
git switch -qc chore/bump-node-22; is "$(CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/task-reminder.sh)" '' 'a branch that only looks like an ID'; git switch -q main; git branch -qD chore/bump-node-22
echo '# x' > docs/tasks/T-012.md; has "$(next APP-PAY-02)" 'docs/tasks/T-012.md'; rm docs/tasks/T-012.md   # its note still has the old number
# A mistyped ID is reported; a pin copied from the ID column is one pin.
areas 'APP-PAY-02 (was T-012), see D-007' '| APP-UI-9 | typo | feat | P0 | | | todo | AI | | | | |
| APP-UI-10 | a | feat | P1 | | | todo | AI | | | | |
| APP-PAY-02 (was T-012) | b | feat | P1 | | | todo | AI | | | | |'
out="$(next)"; has "$out" 'a row is skipped, because its ID is not one like APP-PAY-05 or T-012: APP-UI-9'; has "$out" 'because: it is pinned'; hasnt "$out" 'more than one task'
# With equal scores the order of the rows decides, also after the owner swaps them.
areas _none_ '| APP-UI-09 | a | feat | P1 | | | todo | AI | | | | |
| APP-PAY-02 | b | feat | P1 | | | todo | AI | | | | |'
is "$(order)" 'APP-UI-09 APP-PAY-02' 'row order'; has "$(next)" 'same score, so the one listed first'
areas _none_ '| APP-PAY-02 | b | feat | P1 | | | todo | AI | | | | |
| APP-UI-09 | a | feat | P1 | | | todo | AI | | | | |'
is "$(order)" 'APP-PAY-02 APP-UI-09' 'swapped rows'; hasnt "$(next)" 'jumps the agreed order'
# An urgent task may go ahead of a higher priority, and says so.
areas _none_ '| APP-UI-09 | a | feat | P1 | | | todo | AI | | | | |
| APP-PAY-02 | b | feat | P2 | now | | todo | AI | | | | |'
has "$(next)" 'jumps the agreed order: it is P2, and APP-UI-09 is P1'
# What it reports: another project's code, an unknown area, a ranking nobody agreed.
areas _none_ '| ZED-PAY-01 | a | feat | P1 | | | todo | AI | | | | |
| APP-XX-02 | b | feat | P1 | | | todo | AI | | | | |' _not yet_
out="$(next --check || true)"; has "$out" 'ZED-PAY-01'; has "$out" 'APP-XX-02'; has "$out" 'not agreed the ranking'
git checkout -q -- docs

# Archiving by area: a milestone waits for its steps, and the old number still works.
areas T-012 '| APP-PAY-01 | milestone | feat | P1 | | | todo | AI | | | | |
| APP-PAY-01.1 | step | feat | P1 | | | todo | AI | | | | |
| APP-PAY-02 (was T-012) | b | feat | P1 | | | todo | AI | | | | |'
echo '# note' > docs/tasks/APP-PAY-02.md; echo '- **Proof needed:** tested' > docs/tasks/T-012.md; echo '# step' > docs/tasks/APP-PAY-01.1.md; git add -A; git commit -qm areas
if out="$(bash scripts/archive.sh APP-PAY-01 '#1' 2>&1)"; then fail 'a milestone with an open step was archived'; fi
has "$out" 'APP-PAY-01.1'; is "$(git status --porcelain)" '' 'a refused milestone changes nothing'
# A note an old branch brought in under the old number counts too, its proof included.
if out="$(bash scripts/archive.sh APP-PAY-02 '#2' 2>&1)"; then fail 'the note with the old number was missed'; fi; has "$out" 'docs/tasks/T-012.md'
echo '# old note' > docs/tasks/T-012.md; git add -A; git commit -q --amend --no-edit
bash scripts/archive.sh T-012 '#2' --date 2026-06-10 >/dev/null; [ -f docs/archive/APP-PAY-02.md ] && [ -f docs/archive/T-012.md ] && [ ! -e docs/tasks/T-012.md ] || fail 'archiving by the old number'
has "$(tail -n 1 docs/tracker.md)" '| APP-PAY-02 (was T-012) | b | 2026-06-10 |'; has "$(cat docs/tracker.md)" '**Pin:** _none_'
bash scripts/archive.sh APP-PAY-01.1 '#3' >/dev/null; bash scripts/archive.sh APP-PAY-01 '#4' >/dev/null
[ -f docs/archive/APP-PAY-01.1.md ] || fail 'the note of a step'; has "$(next)" 'No open tasks'
bash scripts/check-context.sh >/dev/null || fail 'check-context with IDs by area'
sed 's/^| APP-PAY-01 |.*/&\n&/' docs/tracker.md | awk '{ gsub(/\\n/, "\n"); print }' > "$tmp/t"; cp "$tmp/t" docs/tracker.md
if out="$(bash scripts/check-context.sh)"; then fail 'an ID used twice should fail'; fi; has "$out" 'APP-PAY-01'
git reset -q --hard HEAD~1; git clean -qfd docs

# Archiving: the files move, links to and from them are fixed, the row goes to Done.
git checkout -q -- docs
tracker T-005 '| T-005 | Import \| export | feat | P1 | | | review | AI | | | [plan](phases/T-005-import-plan.md), D-007 | keep a \| b |
| T-006 | Next | feat | P1 | | | todo | AI | T-005 | | | see [note](tasks/T-005.md#why) |'
cat > docs/tasks/T-005.md <<'MD'
# T-005
[plan](../phases/T-005-import-plan.md) · [other](T-006.md) · [tracker](../tracker.md) · [web](https://example.com/docs/tasks/T-005.md)
MD
echo '[note](../tasks/T-005.md) [phases](README.md) [shared](02-big.md#x)' > docs/phases/T-005-import-plan.md
echo 'shared' > docs/phases/02-big.md
echo '# T-006, after `docs/tasks/T-005.md`, not docs/tasks/T-005.md.bak-1 [x](T-005.md)' > docs/tasks/T-006.md
printf '\nSee [the plan](../docs/phases/T-005-import-plan.md "title").\n\n[ref]: ../docs/tasks/T-005.md\n' >> context/gotchas.md
printf '[plan](docs/phases/T-005-import-plan.md)' > NOTES.md
git add -A && git commit -qm tasks
before="$(git status --porcelain)"
if bash scripts/archive.sh T-999 '#1' >/dev/null 2>&1; then fail 'archiving an unknown task should fail'; fi
is "$(git status --porcelain)" "$before" 'a failed archive changes nothing'
limit bash scripts/archive.sh T-5 '#34' --date 2026-06-10 >/dev/null
[ -f docs/archive/T-005.md ] && [ -f docs/archive/T-005-import-plan.md ] || fail 'files not archived'
[ ! -e docs/tasks/T-005.md ] && [ ! -e docs/phases/T-005-import-plan.md ] || fail 'files left behind'
is "$(tail -n 1 docs/tracker.md)" '| T-005 | Import \| export | 2026-06-10 | #34 · [note](archive/T-005.md) · [plan](archive/T-005-import-plan.md), D-007 · keep a \| b |' 'Done row'
is "$(grep -c '^| T-005 ' docs/tracker.md)" 1 'one row left'
has "$(cat docs/tracker.md)" '**Pin:** _none_'; has "$(cat docs/tracker.md)" '[note](archive/T-005.md#why)'
is "$(sed -n 2p docs/archive/T-005.md)" '[plan](T-005-import-plan.md) · [other](../tasks/T-006.md) · [tracker](../tracker.md) · [web](https://example.com/docs/tasks/T-005.md)' 'links in the note'
is "$(cat docs/archive/T-005-import-plan.md)" '[note](T-005.md) [phases](../phases/README.md) [shared](../phases/02-big.md#x)' 'links in the plan'
has "$(cat docs/tasks/T-006.md)" 'after `docs/archive/T-005.md`'; has "$(cat docs/tasks/T-006.md)" '[x](../archive/T-005.md)'
has "$(cat context/gotchas.md)" '(../docs/archive/T-005-import-plan.md "title")'; has "$(cat context/gotchas.md)" '[ref]: ../docs/archive/T-005.md'
is "$(cat NOTES.md)" '[plan](docs/archive/T-005-import-plan.md)' 'links in a root file'
is "$(order)" 'T-006' 'archiving frees the task that needed it'
bash scripts/check-context.sh >/dev/null || fail 'check-context after archiving'

# Proof: a note that says what the task needs is archived only when it has it, with evidence.
# A note without those lines (T-005 above) or with "none" isn't checked.
git add -A && git commit -qm archived
# proof <archived|refused> <text expected in the output> <lines in the note>
proof() {
  local rc=0 out got=archived
  printf '# T-006\n\n%s\n' "$3" > docs/tasks/T-006.md; git add docs/tasks/T-006.md
  before="$(git status --porcelain)"
  out="$(bash scripts/archive.sh T-006 '#36' --date 2026-06-10 2>&1)" || rc=$?
  [ "$rc" -eq 0 ] || got=refused
  is "$got" "$1" "proof [$3]: $out"; has "$out" "$2"
  if [ "$got" = refused ]; then is "$(git status --porcelain)" "$before" 'a refused archive changes nothing'; fi
  row="$(grep '^| T-006 ' docs/tracker.md)"; kept="$(cat docs/archive/T-006.md 2>/dev/null || true)"
  git reset -q --hard
}
need='- **Proof needed:**' got='- **Proof reached:**' waive='- **Proof waived:**'
proof archived 'is archived' "$need none"
proof archived 'is archived' "$need"
proof archived 'is archived' "$got built"
proof refused 'needs "tested" and records no proof yet' "$need tested"
proof refused 'has reached "built"' "$need tested
$got built: make, 2026-06-09"
proof refused 'says so without evidence' "$need tested
$got tested"
proof refused 'says so without evidence' "$need tested
$got tested: <what ran>"
proof refused 'records no proof yet' "$need tested
$got not tested yet: no device"
proof refused '"testd" is not a level' "$need testd
$got accepted: owner, 2026-06-09"
proof refused 'records no proof yet' "$need tested
<!--
$got tested: an example
-->"
proof archived 'is archived' "$need \`Tested\`
$got **tested**, 31/31 passed, 2026-06-09"
proof archived 'is archived' "$need integrated (with the importer)
$got built: make
$got real use: imported the June file on the office PC, 2026-06-09"
hasnt "$row" 'waived'
proof refused 'Only if the owner decides' "$need accepted
$waive owner, 2026-06-09:"
proof refused 'Only if the owner decides' "$need accepted
$waive too slow to test"
proof refused 'names more than one level' "$need built and tested
$got built: make"
proof refused 'names more than one level' "$need tested, then accepted by the owner
$got accepted: owner, 2026-06-09"
for text in 'owner has not been asked yet' 'owner: no' 'owner, soon: no device' 'owner, 2026-06-09: "<their reason>"'; do
  proof refused 'Only if the owner decides' "$need accepted
$waive $text"
done
proof archived 'proof waived by the owner' "$need real use
$got tested: 31/31
$waive owner, 2026-06-09: \"no test device until July\""
has "$row" '#36 · proof waived by the owner · [note](archive/T-006.md)'; has "$kept" 'no test device until July'
# The template as it comes: refused until it's filled in.
proof refused 'is not a level' "$(cat docs/templates/task-note.md)"
# A task without a note isn't checked either, and the proof lines don't disturb the ranking.
echo "$need tested" > docs/tasks/T-006.md; is "$(order)" 'T-006' 'ranking with proof lines'
git reset -q --hard; git rm -q docs/tasks/T-006.md; bash scripts/archive.sh T-006 - >/dev/null || fail 'a task without a note'
git reset -q --hard

# The reference goes in the right column, and a Done table without one stops the archive.
sed 's,^| ID | Item | Done (date) | PR / SHA |,| ID | Item | Pri | Link |,' docs/tracker.md > "$tmp/t" && cp "$tmp/t" docs/tracker.md
limit bash scripts/archive.sh T-006 '#35' >/dev/null
has "$(tail -n 1 docs/tracker.md)" '| T-006 | Next | | #35 · [note](archive/T-006.md)'
git reset -q && git checkout -q -- docs && rm -f docs/archive/T-006.md
sed 's,PR / SHA,Pri,' docs/tracker.md > "$tmp/t" && cp "$tmp/t" docs/tracker.md
if bash scripts/archive.sh T-006 '#35' >/dev/null 2>&1; then fail 'a Done table without a PR column should fail'; fi
[ -f docs/tasks/T-006.md ] || fail 'a failed archive moved a file'
git checkout -q -- docs

# Each new check fails when it should.
check_fails() { local out; if out="$(bash scripts/check-context.sh)"; then fail "check-context should fail: $1"; fi; has "$out" "$1"; }
sed 's/| todo | AI | T-005/| paused | AI | T-005/' docs/tracker.md > "$tmp/t" && cp "$tmp/t" docs/tracker.md
check_fails 'FAIL: T-006 has an unknown status: paused'
sed 's/| paused | AI | T-005/| done | AI | T-005/' "$tmp/t" > docs/tracker.md
check_fails 'FAIL: T-006 is done but still under Active'
git checkout -q -- docs
head -c 8192 /dev/zero | tr '\0' x > docs/tasks/T-006.md
bash scripts/check-context.sh >/dev/null || fail 'a note of exactly 8 KB should pass'
echo x >> docs/tasks/T-006.md; check_fails 'docs/tasks/T-006.md is 8194 bytes'
git checkout -q -- docs
head -c 8192 /dev/zero | tr '\0' x >> context/SESSION-HANDOFF.md; check_fails 'context/SESSION-HANDOFF.md is'
git checkout -q -- context

# A plan says when the grill was, or why it isn't needed. Plans from before that line pass.
echo '- **Status:** x' > docs/phases/APP-UI-01-plan.md; bash scripts/check-context.sh >/dev/null || fail 'an older plan should pass'
cp docs/templates/slice-plan.md docs/phases/APP-UI-01-plan.md; check_fails "docs/phases/APP-UI-01-plan.md: its Grill line isn't filled in"
echo '- **Grill:**' > docs/phases/APP-UI-01-plan.md; check_fails "its Grill line isn't filled in"
for text in '2026-06-09: cards first' '`not needed`, one task'; do
  echo "- **Grill:** $text" > docs/phases/APP-UI-01-plan.md; bash scripts/check-context.sh >/dev/null || fail "grill: $text"
done
rm docs/phases/APP-UI-01-plan.md

# Findings: the briefing counts only those waiting for review, and an F- number is used once.
brief() { CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/session-start.sh 2>/dev/null; }
case "$(brief)" in *'Findings waiting'*) fail 'no findings yet' ;; esac
cp docs/findings.md "$tmp/findings"
awk '{print} /^## /{t = $2} /^[|]---/{ if (t == "To") print "| F-002 | b | x | y | confirmed | fix |\n| F-003 | c | x | y | suspected | drop |"; else print "| F-001 | a | dropped |" }' "$tmp/findings" > docs/findings.md
has "$(brief)" "review: 2 (docs/findings.md"; bash scripts/check-context.sh >/dev/null || fail 'findings should pass'
echo '| F-002 | b | fixed |' >> docs/findings.md; check_fails 'duplicate ids in docs/findings.md: F-002'
cp "$tmp/findings" docs/findings.md

# This repo runs on its own kit: shared files at the root match the template.
for d in scripts .claude/commands .claude/hooks docs/process docs/templates docs/tasks/README.md docs/archive/README.md docs/session-notes/README.md docs/phases/README.md; do
  while IFS= read -r f; do
    cmp -s "$root/skills/new-project/template/$f" "$root/$f" || fail "$f differs between the repo root and the template"
  done < <(cd "$root/skills/new-project/template" && find "$d" -type f)
done

echo "tasks: all good"
