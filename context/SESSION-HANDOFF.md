# Session handoff

**Last updated:** 2026-12-28

> Rules for this file (assistant):
> - A short summary of the **project** for whoever comes next, whatever their task. Rewrite it; it isn't a log. Limit: 8 KB.
> - Where a **task** stands goes in `docs/tasks/T-NNN.md`. What's next comes from `bash scripts/next-task.sh`. Don't repeat either here.
> - Use absolute dates, PR numbers and commit SHAs. The owner's decisions go in the decision register, in their words.

## First thing next session

1. Say "pick up" (Claude Code: `/pickup`). `bash scripts/next-task.sh` names the task.

<!-- Add a step here only if every session must do or know it before picking a task, e.g. "main is red: see PR #12". Remove it when it's no longer true. -->

## Where the project stands
- 1.3.0 is released (one outcome per session, task notes, ranking, archiving; #9, `b640852`). The owner installed it on the iMac on 2026-12-25. The smoke tests pass there (Linux). The owner has no Mac, so nothing is tested on macOS (T-003). PR #9's manual checklist has no reported result yet.
- 1.4.0 is merged (update command, #10, `6119d94`). The owner's order after it: T-006 (reassess), T-007 (dashboard), one session each. The owner's eight projects are all on 1.4.0 since 2026-12-27 (T-010).
- 1.5.0 is merged (an agreed plan runs without per-PR approvals, D-014; #11, `80a5cda`). It is installed on the iMac server. The projects registered there have update PRs from 2026-12-28; projects on other machines are still on 1.4.0.
- Projects already on the kit keep their own copies of its files and change only when the `update-project` skill runs there and its PR is merged.
- Files under `skills/new-project/template/` have a copy at the repo root. Change both, and follow "Releasing" in `docs/architecture.md`: a test fails without the snapshot.

## Archive
- [Sessions of 2026-12-13 and 2026-12-25 (kit adopted, T-004 planned)](../docs/archive/2026-12-25-handoff.md)
