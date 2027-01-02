# Tracker

Every work item lives here. Notes and the handoff point to items by ID and don't repeat them.

## How to use

- **ID:** project code, area and number: `APP-PAY-05`; a step of it is `APP-PAY-05.1`. Never changed or reused ([naming](process/naming.md)).
- **Item:** a short title, about 60 characters. The detail goes under **Notes**.
- **Order of the rows:** the order the owner agreed, which decides between tasks that rank the same. A new task goes below the others of its priority. Changing a priority, urgency, due date or the order needs the owner's yes ([grill](process/grill.md)).
- **Type:** `feat` · `fix` · `spike` (research or prototype) · `docs` · `build` · `test` · `chore` · `decision` (an item whose output is a register entry).
- **Priority:** `P0` (blocks everything) · `P1` (this phase) · `P2` (next) · `P3` (someday).
- **Urgency:** `now` · `soon` · `whenever` (or empty). The assistant suggests it when it logs a task; the owner can overrule it.
- **Due:** `YYYY-MM-DD`, only for a real deadline. It counts as `soon` from 14 days before and as `now` from 3 days before.
- **Status:** `todo` · `in progress` · `blocked` (something outside the tracker is in the way: say what) · `review` (PR open) · `owner-test` (waiting for the owner to check it) · `done`.
- **Who:** `AI` (the assistant can do it alone) · `Owner` (needs the owner: a decision, a manual check, accounts, money) · `Both`.
- **Needs:** what must be true before it can start, separated by commas: `APP-IMP-02` (that task is done) · `D-007` (that decision is accepted) · `from 2027-01-10` (not before that date) · `machine: macos` (a hostname, or `macos`, `linux` or `windows`). Anything else counts as unmet until you remove it. A task waiting on another one stays `todo`: it frees up by itself.
- **Branch:** the branch that has claimed the task. A branch with the task's ID in its name (`feat/APP-IMP-02-csv-import`) counts as a claim too.
- **Link:** PR, D-number, or phase doc. The task's own note is `docs/tasks/<ID>.md`.
- **What's next** isn't written here: `bash scripts/next-task.sh` works it out. "Do APP-IMP-02 next" goes in the **Pin** line, one task at most.
- When an item is done, `bash scripts/archive.sh APP-IMP-02 "#34"` moves it to **Done** and its note and plan to `archive/`.
- New ideas go in **Inbox / ideas** until they're triaged into a priority. Triaging is quick; ask the owner during `/whats-next` if it's unclear.

## Project code and areas

**Project code:** KIT

**Ranking agreed:** _not yet_

| Code | Area |
|---|---|
| FND | Foundation: the plugin, the template, platforms |
| SET | Setting up a project: offer, scaffold, bootstrap, registry |
| TSK | Tasks and sessions: ranking, notes, archiving, grill |
| UPD | Updating projects that are on the kit |
| DSH | Dashboard |
| AGT | Agents: delegation, approvals, permissions |

## Active

**Pin:** _none_

| ID | Item | Type | Pri | Urgency | Due | Status | Who | Needs | Branch | Link | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| T-001 | Server-hosted hub built with `dashboard/build.py` | feat | P1 | whenever | | todo | AI | | | D-006 | Lives in its own private repo; this repo only gets fixes it needs |
| T-002 | Registry: a column or flag for "tracked, not on the kit" | feat | P3 | whenever | | todo | AI | | | D-005 | The dashboard reads the files today |
| T-003 | Test on macOS (bash 3.2, BSD tools) | test | P3 | whenever | | todo | Owner | machine: macos | | [note](tasks/T-003.md) | A contributor offered to run it; the owner accepted on 2027-01-02. Waiting for their result. The owner has no Mac. Lowered from P2 |
| T-006 | Reassess: `docs/process/reassess.md` and `/reassess`, suggested by pickup | feat | P1 | whenever | | todo | AI | T-004, D-011 | | D-011 | Step 3. After T-004. Suggest it when: more than 3 tasks are "now"; more than half of open tasks are P0/P1; rank 1 was decided by task number only; a phase just finished; an open task is untouched for 30 days. Output: one table (raise, lower, split, merge, park, drop, with reasons), approved once by the owner |
| KIT-DSH-06 | Project map: the Decisions and Axo views | feat | P2 | | | todo | AI | KIT-DSH-04 | | D-021 | Decisions needs links that can be read from the register first |
| KIT-TSK-04 | Ranking sessions: new task IDs and an agreed order for each project | chore | P2 | | | todo | Both | | | D-019, D-020 | 13 projects, one at a time, a small one first (dean has 5 open tasks). Then this repo. Redo `cards-core` from fresh: its trial branch is out of date |
| T-008 | Make the new-project skill available to Codex | feat | P2 | whenever | | todo | AI | | | | The plugin and its offer are Claude Code only today |
| T-009 | Permissions: `git push -u origin` is allowed for any branch, so `git push -u origin main` skips the "ask" rule | fix | P2 | whenever | | todo | AI | | | | Template and this repo |
| T-011 | `update-project`: don't list squash-merged branches as unmerged; have the skill also put `PROJECT_STATUS.md` "Next up" in the order of `next-task.sh`; say a task note isn't needed when the tracker row holds everything; put dependencies that are only written in a task's notes under Needs, and `machine: <hostname>` on a task tied to one machine; check that the project's own installer or build doesn't ship the kit's `scripts/` | fix | P2 | whenever | | todo | AI | | | D-013 | Found in T-010. `task_branches()` in `update.py` uses `git for-each-ref --no-merged`, which can't see squash merges. Suggested priority and urgency |
| KIT-AGT-02 | Use fewer tokens when agents work together (1.11.0) | feat | P2 | now | | todo | AI | from 2027-01-16 | | [note](tasks/KIT-AGT-02.md), D-023, #22 | Merged and rolled out. Left: measure the real saving. Suggested priority and urgency |

## Inbox / ideas

| ID | Idea | Raised (date, by) | Notes |
|---|---|---|---|
| T-014 | Claude Code hook that blocks a delegation without a named model and effort | 2027-01-01, AI | D-015 is instructions only; this would enforce the part that matters most for usage |
| KIT-TSK-05 | Ranking follows a task that waits on another project | 2027-01-02, a contributor | Not agreed yet. Today a need in another project counts as unmet until someone removes it. Suggested P2, whenever |
| KIT-DSH-07 | Project map: clearer lines and progress counts | 2027-01-02, a contributor | Not agreed yet. Suggested P2, whenever. Fits with KIT-DSH-06 |
| KIT-DSH-08 | Park quiet projects | 2027-01-02, a contributor | Not agreed yet. Suggested P3, whenever |

## Done

| ID | Item | Done (date) | PR / SHA |
|---|---|---|---|
| T-100 | Stack-neutral plugin | 2026-12-02 | #1 |
| T-101 | POSIX awk handoff count | 2026-12-02 | #2 |
| T-102 | README cover | 2026-12-02 | #3 |
| T-103 | Offer the kit when planning starts; lessons improver (1.1.0) | 2026-12-13 | #4 |
| T-104 | Projects dashboard (1.2.0) | 2026-12-13 | #5 |
| T-105 | Dashboard: extra per-project links (`--extra`) for the hosted hub | 2026-12-13 | #7 |
| T-004 | One-outcome sessions, task notes, ranking script, archiving | 2026-12-25 | [#9](https://github.com/TLaw763/llm-project-kit/pull/9), b640852 · [note](archive/T-004.md) · [plan](archive/T-004-one-outcome-sessions-plan.md), D-008, D-009, D-010, D-012 |
| T-005 | Update command: record the kit version in each project, bring adopted projects up to date, convert their trackers | 2026-12-25 | [#10](https://github.com/TLaw763/llm-project-kit/pull/10), 6119d94 · [note](archive/T-005.md) · [plan](archive/T-005-update-command-plan.md), D-013 |
| T-010 | Update the owner's projects to 1.4.0 with the `update-project` skill, one project and one PR at a time, a small one first | 2026-12-27 | one PR per project · [note](archive/T-010.md) · D-013 · all eight done |
| T-012 | Agreed plans run without approvals (1.5.0), then update the projects on the kit | 2026-12-28 | #11 · D-014 · The projects' working rules already say it; the update brings the files and the permission entries |
| T-013 | Orchestration policy and `orchestrate` skill (1.6.0) | 2027-01-01 | [#13](https://github.com/TLaw763/llm-project-kit/pull/13), cfa7751 · D-015 · After the merge, projects get it through `update-project` |
| T-015 | Check a new idea in a few lines before setup or a plan | 2027-01-01 | [#15](https://github.com/TLaw763/llm-project-kit/pull/15), 3f820f9 · D-016 · Proposed by a contributor; D-016 accepted 2027-01-01 |
| T-016 | Proof before done: a note states the proof it needs, and `archive.sh` checks it | 2027-01-01 | [#16](https://github.com/TLaw763/llm-project-kit/pull/16), ab0d5c5 · D-017 · Proposed by a contributor; D-017 accepted 2027-01-01 |
| T-017 | Let an owner change three delegation limits; failed attempts, unavailable providers, Gemini column | 2027-01-01 | [#17](https://github.com/TLaw763/llm-project-kit/pull/17), b41d18c · D-018 · Proposed by a contributor; D-018 accepted 2027-01-01 |
| KIT-TSK-03 | Readable task IDs, and a grill that agrees the ranking (1.8.0) | 2027-01-01 | [#19](https://github.com/TLaw763/llm-project-kit/pull/19) · D-019, D-020 · The kit's own tasks get their IDs in a ranking session after this |
| KIT-DSH-04 (was T-007) | Project map: see every task and what depends on it | 2027-01-02 | #20 · [plan](archive/KIT-DSH-04-project-map-plan.md), D-021 · Round 1: Constellation, Tracks, Spine (the Git history), Ripple. Round 2 is KIT-DSH-06 |
| KIT-AGT-01 | Log what agents find outside their task, review it with the owner (1.10.0) | 2027-01-02 | #21 · D-022 · Then bring the projects to 1.10.0 |
