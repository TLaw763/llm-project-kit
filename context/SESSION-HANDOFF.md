# Session handoff

**Last updated:** 2026-12-25 · **Latest session:** kit review and plan for one-outcome sessions

> Rules for this file (assistant):
> - **First thing next session** always holds concrete, ordered steps (file, command, decision), never "continue the work".
> - Session blocks go newest first. Keep only the latest **two** here; move older ones to `docs/session-notes/YYYY-MM-DD-<topic>.md` and add a link under **Archive**.
> - Use absolute dates, PR numbers and commit SHAs. Record the owner's decisions in their own words (short quotes) *and* in the decision register.
> - Mark each item as **verified**, **not verified (why)** or **not done**.

## First thing next session

1. T-004: read [the plan](../docs/phases/T-004-one-outcome-sessions-plan.md). Confirm "Proposed details" with the owner, then build it on `feat/T-004-one-outcome-sessions`.
2. Stop when T-004's PR is ready. T-005 to T-007 are separate sessions, in that order.

## Sessions

<!-- Copy this block to the top of this section at the end of each session.

### YYYY-MM-DD: <topic> (<machine>)

**Shipped**
- PR #N `<title>`: merged `<sha>` / open, waiting for review / draft

**Verified**
- <what ran and its result, e.g. "Build and typecheck clean; 14/14 unit tests passed">

**Not verified**
- <what didn't run and why, e.g. "Not checked on a phone: the owner will test tomorrow, checklist in PR #N">

**Owner decisions** (also in the register)
- D-0NN: "<owner's words>"

**Open / next**
- <items, with T-ids>

-->

### 2026-12-25: kit review and plan (MacBook, Zorin)

**Shipped**
- Branch `docs/T-004-plan`: plan, tracker items T-004 to T-009, decisions D-008 to D-011. No code.

**Verified**
- `bash tests/smoke.sh` passes on the current code. The dashboard builds against nine real kit projects.

**Not verified**
- T-009 comes from reading the permission rules, not from trying the push.

**Owner decisions**
- D-008 to D-011.

**Open / next**
- T-004.

### 2026-12-13: project kit adopted

**Shipped**
- Branch `docs/project-kit`: the kit applied to itself (dogfooding).

**Verified**
- `bash scripts/check-context.sh` passes.

**Not verified**
- No code changed.

**Owner decisions**
- Put the repo on the project kit (2026-12-13).

**Open / next**
- See the tracker.

## Archive
- _none yet_
