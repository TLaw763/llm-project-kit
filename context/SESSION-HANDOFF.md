# Session handoff

**Last updated:** 2027-01-02

> Rules for this file (assistant):
> - A short summary of the **project** for whoever comes next, whatever their task. Rewrite it; it isn't a log. Limit: 8 KB.
> - Where a **task** stands goes in `docs/tasks/<ID>.md`. What's next comes from `bash scripts/next-task.sh`. Don't repeat either here.
> - Use absolute dates, PR numbers and commit SHAs. The owner's decisions go in the decision register, in their words.

## First thing next session

1. Say "pick up" (Claude Code: `/pickup`). `bash scripts/next-task.sh` names the task.

<!-- Add a step here only if every session must do or know it before picking a task, e.g. "main is red: see PR #12". Remove it when it's no longer true. -->

## Where the project stands
- 1.3.0 is released (one outcome per session, task notes, ranking, archiving; #9, `b640852`). The owner installed it on the iMac on 2026-12-25. The smoke tests pass there (Linux). The owner has no Mac, so nothing is tested on macOS (T-003). PR #9's manual checklist has no reported result yet.
- 1.4.0 is merged (update command, #10, `6119d94`). The owner's order after it: T-006 (reassess), KIT-DSH-04 (dashboard), one session each. The owner's eight projects are all on 1.4.0 since 2026-12-27 (T-010).
- 1.5.0 is merged (an agreed plan runs without per-PR approvals, D-014; #11, `80a5cda`). It is installed on the iMac server. The projects registered there are on 1.5.0 since 2026-12-28; projects on other machines are still on 1.4.0.
- 1.6.0 is merged (orchestration policy and the `orchestrate` skill, D-015; #13, `cfa7751`). Installed on the development computer and the iMac server on 2027-01-01. Ten of the 12 other projects got it; the last two went straight to 1.7.0. Projects with their own stop list in R-001 now also name the policy's stop points. The five projects that had the old R-001 now let agreed plans run (owner, 2027-01-01). The skill hasn't been tried in a live session.
- 1.7.0 is merged: the idea check (D-016; #15, `3f820f9`), proof before done (D-017; #16, `ab0d5c5`) and delegation limits an owner can change (D-018; #17, `b41d18c`), plus a fix to the update test (#18, `734e821`). Installed on the development computer and the iMac server on 2027-01-01, and merged in all 12 other projects the same day. Not tried in a live session beyond the idea-check runs in #15.
- 1.8.0 (task IDs by area, the grill; D-019, D-020; #19, `ee5fb4a`) and 1.9.0 (the project map, D-021; #20, `8e19415`) are merged. 1.9.0 is installed on the development computer and the iMac server since 2027-01-02; merged in all 12 other projects the same day. Owner, 2027-01-02: "merge all, and do the ranking sessions later", so their tasks keep `T-012` numbers until then (KIT-TSK-04).
- 1.10.0 is merged (agents log what they find outside their task in `docs/findings.md`, D-022; #21, `00d9ee1`). Installed on both machines on 2027-01-02 and rolled out to the projects the same day (state: `PROJECT_STATUS.md`). Not tried in a live delegated run. `cards-core` keeps its own stricter rule (R-011) and its own findings list, which also serves collection, decks and puzzle.
- 1.11.0 is merged (sessions start smaller and summarise earlier, compact text between agents, D-023; #22, `2e9ceff`). Installed on the development computer on 2027-01-02, not yet on the iMac server; rolled out to the projects the same day (state: `PROJECT_STATUS.md`). The expected saving is a simulation: KIT-AGT-02 measures it from 2027-01-16.
- Projects already on the kit keep their own copies of its files and change only when the `update-project` skill runs there and its PR is merged.
- Files under `skills/new-project/template/` have a copy at the repo root. Change both, and follow "Releasing" in `docs/architecture.md`: a test fails without the snapshot.

## Archive
- [Sessions of 2026-12-13 and 2026-12-25 (kit adopted, T-004 planned)](../docs/archive/2026-12-25-handoff.md)
