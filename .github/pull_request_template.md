## What and why
<!-- 2–4 sentences: the behaviour change and the reason. -->

**Tracker:** T-…  **Decisions:** D-…  **Phase:** …

## Changes
<!-- Bullets per area: core / adapter / addon / ui / resources / tests / docs / build -->

## Verification
<!-- Quote real results. Say what was NOT covered and why. -->
- Build:
- Unit:
- Integration:
- Manual: ⏳ owner to run the checklist below
- Not covered:

## Manual test checklist (owner, in Archicad)
<!-- From docs/templates/manual-test.md. Include the fixture file and expected results. -->
| # | Step | Expected | Result |
|---|---|---|---|
| 1 | | | |

## Risk and rollback
<!-- What could break; how to undo (revert this PR? anything else?). -->

## Checklist
- [ ] Builds for every target version and platform available on this machine
- [ ] Tests added or updated for the behaviour change
- [ ] Docs updated (architecture, archicad notes, README build steps) if affected
- [ ] `bash scripts/check-context.sh` passes
- [ ] No secrets, build outputs or real projects committed
- [ ] Tracker item set to `review` / `owner-test`
