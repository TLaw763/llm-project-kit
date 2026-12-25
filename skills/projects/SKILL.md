---
name: projects
description: Overview of every project registered with the project kit on this machine — status, phase, next step, uncommitted work and open PRs — and what needs the owner across all of them. Use when the user asks "what's going on across my projects", "what work is ready or outstanding", "which project should I work on", "list my projects", or wants to register, find or switch to a project.
---

# Projects overview

The registry is a Markdown table of every project on the project kit on this machine. Each project's real state lives in its own repo (`PROJECT_STATUS.md`, `context/SESSION-HANDOFF.md`, `docs/tracker.md`); the registry only says where to look.

The registry script is in the sibling `new-project` skill: `<this skill's base directory>/../new-project/registry.sh`.

## Overview ("what's going on", "what's outstanding")

1. Run `bash <registry.sh> status --fetch` (drop `--fetch` if the network is slow or offline). It prints, per project: last updated, status, phase, kit version, the next task (ranked by the kit's `next-task.sh`), the first lines of "First thing next session", git branch, uncommitted files, ahead/behind, and open PRs.
2. For projects where something needs the owner, read the "Waiting on the owner" section of their `PROJECT_STATUS.md` and the tracker rows marked `Owner`.
3. Reply grouped like this, one line per item, and keep it short:
   - **Needs you:** decisions, PR reviews or merges, manual tests, dated items, across all projects. Most blocking first.
   - **Ready for me:** the next step in each project that the assistant can do alone.
   - **Stale or drifting:** handoffs older than about two weeks, local `main` behind, uncommitted work, folders missing on this machine, kit version older than the installed one (the `update-project` skill updates it).
   - **Recommendation:** which project to work on next, and why (one line).
4. Don't change any project from here. To work on one, the owner opens a session in its folder (or you `cd` there when they say go) and runs "pick up where we left off".

## Dashboard ("show me the dashboard", "open the overview")

`bash <this skill's base directory>/../../dashboard/dashboard.sh serve` builds and serves a read-only page with one card per registered project, on `http://127.0.0.1:8765`. Run it in the background and give the owner the URL. Stop it when they're done.

## Register, find, remove

- **Register** an existing kit project: `bash <registry.sh> add "<name>" "<folder>" "<repo URL or ->" "<what it is>"`. If the folder isn't on the kit yet, use the `new-project` skill instead (adopt mode).
- **Find:** `bash <registry.sh> list`, or read the file (`bash <registry.sh> path`).
- **Remove or rename:** edit the registry file directly after telling the owner which row changes. Removing a row never touches the project.

Projects that aren't on the kit (no `PROJECT_STATUS.md`) can still appear in an overview if the owner asks. Report their git state and open PRs, and offer to adopt them.
