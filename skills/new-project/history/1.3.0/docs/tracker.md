# Tracker

Every work item lives here. Notes and the handoff point to items by ID and don't repeat them.

## How to use

- **ID:** `T-NNN`, never reused.
- **Type:** `feat` · `fix` · `spike` (research or prototype) · `docs` · `build` · `test` · `chore` · `decision` (an item whose output is a register entry).
- **Priority:** `P0` (blocks everything) · `P1` (this phase) · `P2` (next) · `P3` (someday).
- **Urgency:** `now` · `soon` · `whenever` (or empty). The assistant suggests it when it logs a task; the owner can overrule it.
- **Due:** `YYYY-MM-DD`, only for a real deadline. It counts as `soon` from 14 days before and as `now` from 3 days before.
- **Status:** `todo` · `in progress` · `blocked` (something outside the tracker is in the way: say what) · `review` (PR open) · `owner-test` (waiting for the owner to check it) · `done`.
- **Who:** `AI` (the assistant can do it alone) · `Owner` (needs the owner: a decision, a manual check, accounts, money) · `Both`.
- **Needs:** what must be true before it can start, separated by commas: `T-012` (that task is done) · `D-007` (that decision is accepted) · `from 2027-01-10` (not before that date) · `machine: macos` (a hostname, or `macos`, `linux` or `windows`). Anything else counts as unmet until you remove it. A task waiting on another one stays `todo`: it frees up by itself.
- **Branch:** the branch that has claimed the task. A branch with the task's number in its name (`feat/T-012-csv-import`) counts as a claim too.
- **Link:** PR, D-number, or phase doc. The task's own note is `docs/tasks/T-NNN.md`.
- **What's next** isn't written here: `bash scripts/next-task.sh` works it out. "Do T-012 next" goes in the **Pin** line, one task at most.
- When an item is done, `bash scripts/archive.sh T-012 "#34"` moves it to **Done** and its note and plan to `archive/`.
- New ideas go in **Inbox / ideas** until they're triaged into a priority. Triaging is quick; ask the owner during `/whats-next` if it's unclear.

## Active

**Pin:** _none_

| ID | Item | Type | Pri | Urgency | Due | Status | Who | Needs | Branch | Link | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| T-001 | Bootstrap session: define the project, decide the starter decisions, fill in status, scope, roadmap | decision | P0 | now | | todo | Both | | | `/bootstrap` | |

## Inbox / ideas

| ID | Idea | Raised (date, by) | Notes |
|---|---|---|---|

## Done

| ID | Item | Done (date) | PR / SHA |
|---|---|---|---|
