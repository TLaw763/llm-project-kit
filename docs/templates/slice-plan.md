# Slice plan: T-NNN <title>

> Required for work bigger than about a day, or anything touching several components. The owner approves it before code starts.

- **Tracker item / phase:** T-NNN · Phase N
- **Decisions it depends on:** D-… (all must be `Accepted`)
- **Branch:** `<type>/T-NNN-short-name`

## Behaviour
- **Before:** what happens today
- **After:** what happens when this ships (user-visible, testable)

## Changes
| Area | Files or components | What changes |
|---|---|---|
| core | | |
| adapter | | |
| addon / ui / resources | | |
| tests | | |
| docs | | |

## Archicad-specific checks
- Archicad versions and Mac architectures affected (D-002 / D-003):
- Undo/redo behaviour:
- Teamwork/reservation impact:
- Units and locale:
- Effect on existing projects or saved data:

## Risks
- What could go wrong, and how we'd notice

## Verification plan
- Unit:
- Integration (fixture, JSON commands):
- Manual checklist (owner):

## Rollback
How to undo it if it's bad after merging (revert the PR? data migration?).

## Out of scope
What this slice deliberately doesn't do.
