# Slice plan: T-004 One-outcome sessions, task ranking and archiving

- **Tracker item / phase:** T-004 · Rollout and dogfooding
- **Decisions it depends on:** D-008, D-009, D-010, D-012 (Accepted 2026-12-25). D-011 shapes T-006 and T-007.
- **Branch:** `feat/T-004-one-outcome-sessions`
- **Written:** 2026-12-25, from a review of the kit with the owner. "Proposed details" came from the assistant and were confirmed on 2026-12-25 (D-012).

## Why
Sessions start on one task, finish it, then drift into three or four others. They run out of context and get summarised, handoffs mix topics, and parallel sessions edit the same files. The kit resumes a *project*; it has no way to start, hold or hand over a single *task*.

## Behaviour
- **Before:** `/pickup` loads the whole project from one shared handoff and recommends a step. Nothing says what to do when a new topic comes up. Finished notes and plans stay beside open ones.
- **After:** "pick up" names exactly one ranked task and reads only that task's note. The session stays on that outcome, parks new topics, and stops when it's done. Finished notes are archived.

## Agreed with the owner

### One outcome per session (D-008)
- The scope is one outcome, not literally the first prompt. Testing, fixing what the task broke, review and merge stay in the session.
- A quick side question gets answered, then back to the task.
- A new topic: log it in the tracker, write a short handoff, and ask "open a new session for this?". The owner can always say "stay here".
- Task finished: wrap up and stop. Don't offer to start the next task in the same session.
- Where the tool can open a session (T3 Code), open it after the owner's yes. Elsewhere, print a prompt to paste.
- Parallel sessions: one task, one branch, one worktree each. The tracker records which branch has claimed a task.
- It's an instruction, not a lock. In Claude Code, a `UserPromptSubmit` hook can repeat the current task in one short line. Other tools rely on `AGENTS.md`.

### Ranking (D-009)
- Priority and urgency are stored in the tracker. The score is worked out by a script and never stored.
- First remove what can't start: blocked, claimed, waiting on the owner, not due yet, or needing another machine.
- Score: P0/P1/P2/P3 = 40/30/20/10; urgency now/soon/whenever = 15/5/0; +2 for each open task it unblocks, up to 6. A due date raises urgency as it gets closer.
- Ties: unblocks most, then earliest due date, then lowest T-number. There is always exactly one rank 1.
- One pin per project ("do T-036 next") puts a task on top until it's done or unpinned. A blocked task can't be picked, even when pinned.
- The assistant suggests urgency when it logs a task; the owner can overrule it.
- `/pickup` replies with the top task, why it won and the runner-up, then waits for the owner's go. `/pickup T-NNN` takes that task.

### Task notes and archive (D-010)
- An open task's note is `docs/tasks/T-NNN.md`. Pickup reads the winning task's note, the working rules and the decisions it links, and no other notes.
- At wrap-up, a finished task's lasting facts go to the decision register or gotchas first. Then a script moves its note and plan to `docs/archive/`, fixes links, and moves the tracker row to Done.
- Agents search the archive only when they need history. Nothing is deleted.
- `context/SESSION-HANDOFF.md` shrinks to a short project summary, because the script now chooses what's next.

## Changes
| Area | Files | What changes |
|---|---|---|
| Scripts | `scripts/next-task.sh`, `scripts/archive.sh` (new) | Ranking; archiving |
| Rules | `AGENTS.md` §1, §2 | One-outcome rule, task notes, claims, archive |
| Commands | `/pickup`, `/whats-next`, `/wrap-up` | Use the scripts and task notes |
| Tracker | `docs/tracker.md` | Urgency, due date, "Needs" and claimed branch; pin line |
| Checks | `scripts/check-context.sh` | Fail on unknown statuses, done tasks still under Active, and oversized notes or handoffs (today it counts session blocks only) |
| Hooks | `.claude/hooks/`, `.claude/settings.json` | Briefing shows the rank 1 task; optional one-line task reminder |
| Tests, docs | `tests/smoke.sh`, `README.md` | Cover and describe the above |

Every template file has a copy at the repo root (this repo runs on its own kit). Change both. Bump the plugin version.

## Proposed details
Confirmed by the owner on 2026-12-25 with changes and three additions, recorded as D-012. Where this list differs, D-012 wins: the handoff limit is 8 KB, and the output is tab-separated text.

- Due within 3 days or overdue counts as "now"; within 14 days counts as "soon".
- `Both` tasks can be picked, labelled as needing the owner. `Owner`, `review` and `owner-test` can't.
- Size limits: 8 KB for a task note, 12 KB for the handoff.
- `docs/session-notes/` stays readable; new archives go to `docs/archive/`.
- `next-task.sh` has a machine-readable output, so the dashboard (T-007) reuses it and there is only one ranking implementation.

## Checks
- Works on macOS bash 3.2 and BSD tools, like the existing scripts.
- Table cells can contain escaped pipes (`\|`) and links.
- A tracker without the new columns must still rank (missing urgency = whenever), because adopted projects are only converted by T-005.

## Verification plan
- `bash tests/smoke.sh`: score order, each tie-break, pin, every exclusion, nothing startable, a tracker without the new columns, archive move with links, each new check failing when it should.
- `bash scripts/check-context.sh` on this repo.
- Owner: in a kit project, say "pick up", then bring up an unrelated topic and check it's parked with an offer of a new session.

## Rollback
Revert the PR. Adopted projects have their own copies and aren't affected until T-005.

## Out of scope
T-005 (update command), T-006 (reassess), T-007 (dashboard), T-008 (Codex), T-009 (push permission).
