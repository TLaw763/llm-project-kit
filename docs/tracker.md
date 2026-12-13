# Tracker

Every work item lives here. The handoff points to items by ID and doesn't repeat them.

## How to use

- **ID:** `T-NNN`, never reused.
- **Type:** `feat` · `fix` · `spike` (research or prototype) · `docs` · `build` · `test` · `chore` · `decision` (an item whose output is a register entry).
- **Priority:** `P0` (blocks everything) · `P1` (this phase) · `P2` (next) · `P3` (someday).
- **Status:** `todo` · `in progress` · `blocked` (say on what) · `review` (PR open) · `owner-test` (waiting for the owner to check it) · `done`.
- **Who:** `AI` (the assistant can do it alone) · `Owner` (needs the owner: a decision, a manual check, accounts, money) · `Both`.
- **Link:** PR, D-number, or phase doc.
- When an item is done, move it to **Done** with the date and the merged PR or SHA.
- New ideas go in **Inbox / ideas** until they're triaged into a priority. Triaging is quick; ask the owner during `/whats-next` if it's unclear.

## Active

| ID | Item | Type | Pri | Status | Who | Link | Notes |
|---|---|---|---|---|---|---|---|
| T-001 | Server-hosted hub built with `dashboard/build.py` | feat | P1 | todo | AI | D-006 | Lives in its own private repo; this repo only gets fixes it needs |
| T-002 | Registry: a column or flag for "tracked, not on the kit" | feat | P3 | todo | AI | D-005 | The dashboard reads the files today |
| T-003 | Test on macOS (bash 3.2, BSD tools) | test | P2 | todo | Owner | | |

## Inbox / ideas

| ID | Idea | Raised (date, by) | Notes |
|---|---|---|---|

## Done

| ID | Item | Done (date) | PR / SHA |
|---|---|---|---|
| T-100 | Stack-neutral plugin | 2026-12-02 | #1 |
| T-101 | POSIX awk handoff count | 2026-12-02 | #2 |
| T-102 | README cover | 2026-12-02 | #3 |
| T-103 | Offer the kit when planning starts; lessons improver (1.1.0) | 2026-12-13 | #4 |
| T-104 | Projects dashboard (1.2.0) | 2026-12-13 | #5 |
| T-105 | Dashboard: extra per-project links (`--extra`) for the hosted hub | 2026-12-13 | #7 |
