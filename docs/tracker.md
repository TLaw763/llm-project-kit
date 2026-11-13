# Tracker

Every work item lives here. The handoff points to items by ID and doesn't repeat them.

## How to use

- **ID:** `T-NNN`, never reused.
- **Type:** `feat` · `fix` · `spike` (research or prototype) · `docs` · `build` · `test` · `chore` · `decision` (an item whose output is a register entry).
- **Priority:** `P0` (blocks everything) · `P1` (this phase) · `P2` (next) · `P3` (someday).
- **Status:** `todo` · `in progress` · `blocked` (say on what) · `review` (PR open) · `owner-test` (waiting for the owner to test in Archicad) · `done`.
- **Who:** `AI` (the assistant can do it alone) · `Owner` (needs the owner: a decision, Archicad testing, accounts, money) · `Both`.
- **Link:** PR, D-number, or phase doc.
- When an item is done, move it to **Done** with the date and the merged PR or SHA.
- New ideas go in **Inbox / ideas** until they're triaged into a priority. Triaging is quick; ask the owner during `/whats-next` if it's unclear.

## Active

| ID | Item | Type | Pri | Status | Who | Link | Notes |
|---|---|---|---|---|---|---|---|
| T-001 | Bootstrap session: define the project, decide D-001 to D-010, fill in status, scope, roadmap | decision | P0 | todo | Both | [04-first-session](setup/04-first-session.md) | |
| T-002 | Verify the toolchain on the laptop (and the iMac Pro if D-003 needs it); fill in `context/environment.md` | chore | P0 | todo | Both | [04-first-session](setup/04-first-session.md) | |
| T-003 | Phase 0 spike: build a "hello world" add-on from the CMake template; load it in Archicad | spike | P0 | todo | Both | [roadmap](roadmap.md) | depends on D-001, D-002, D-005; also try one universal build and load it on the iMac Pro, to show Intel is possible |
| T-004 | Sort `inbox/` into the register, tracker and docs | chore | P1 | todo | AI | [inbox](../inbox/README.md) | owner confirms discards |
| T-005 | Turn on the build job in CI (or record why not) | build | P2 | todo | AI | [ci.yml](../.github/workflows/ci.yml) | depends on D-003; watch Actions minutes |

## Inbox / ideas

| ID | Idea | Raised (date, by) | Notes |
|---|---|---|---|

## Done

| ID | Item | Done (date) | PR / SHA |
|---|---|---|---|
