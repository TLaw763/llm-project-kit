# Slice plan: KIT-DSH-04 Project map

- **Tracker item / phase:** KIT-DSH-04 · rollout and dogfooding
- **Decisions it depends on:** D-021 (Spine amended 2027-01-02: the Git history), D-006, D-009
- **Grill:** 2027-01-01: the owner said yes to the views, the opening page, finished tasks and a neutral look with a theme (D-021)
- **Branch:** `feat/KIT-DSH-04-project-map`
- **Mode:** A direct

## Behaviour
- **Before:** the dashboard is a grid of cards and tables. What depends on what can't be seen.
- **After:** it opens on a full-screen map of every task. Four views of the same network, a side panel for a task, search, a button that copies a prompt, and a "needs you" panel. The cards and project pages stay, one click away.

## Changes
| Area | Files | What changes |
|---|---|---|
| data | `dashboard/build.py` | Git history with its branches (and GitHub, when `gh` is there); tasks with area, needs, state and rank (from `next-task.sh --tsv`); copies all site files and an optional theme |
| logic | `dashboard/site/graph.js` | network and the four layouts. No page access, so it can be tested |
| page | `dashboard/site/map.js`, `map.css`, `index.html` | drawing, zoom, panel, search, keyboard |
| tests | `tests/map.test.cjs`, `tests/smoke.sh` | layouts and data |
| docs | README, architecture | |

## Checks
- Security: everything from a project's files is escaped; no outside scripts or fonts.
- Effect on existing users: links to `#/p/…` keep working. The hosted hub is pinned to an older commit and doesn't change.

## Risks
- Slow or unreadable with hundreds of tasks. Tested with the real projects on this machine.

## Verification plan
- Unit: layouts, branches, cycles, unknown needs, trackers on `T-012`.
- End-to-end: build from real projects, including the `cards-core` trial branch, and look at each view.
- Manual (owner): use it on the cards project.

## Rollback
Revert the PR. Nothing is stored.

## Wrap-up list
- Merging publishes the version, so it waits for the owner.

## Out of scope
Decisions and Axo (KIT-DSH-06), Matrix, editing tasks, live updates.
