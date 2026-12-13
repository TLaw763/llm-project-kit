# Decision register

One row per decision. This is the project's memory of *why*. Read it at the start of every session; check it before suggesting anything that might contradict a past choice.

## How to use

- **Status:** `Open` (needs deciding) · `Proposed` (assistant's recommendation, not yet accepted) · `Accepted` · `Deferred` (on purpose, with a revisit trigger) · `Superseded by D-NNN` · `Amended` (keep the old text and add the amendment with its date).
- **Proposed is not permission.** Don't build on a decision until it's `Accepted`.
- **Owner's words:** record a short quote of what the owner said when deciding, with the date.
- **Consequences:** what the choice results in. What it enables, what it rules out, its cost to reverse, and which phases or files it affects.
- **Revisit when:** the concrete trigger that should reopen it (for example "a second user signs up", "the free tier runs out").
- Big or hard-to-reverse decisions also get an ADR in `adrs/`; link it in the last column.
- Never delete a row. Supersede or amend it.

Drafted 2026-12-13 from the PR history (#1 to #5) and the sessions that built them.

## Register

| ID | Decision | Status | Chosen option | Owner's words (date) | Consequences | Revisit when | ADR / link |
|---|---|---|---|---|---|---|---|
| D-001 | What the kit is | Accepted | A stack-neutral Claude Code plugin; all project state is Markdown in the project repo | owner, 2026-12-02 (#1) | Works with any assistant, machine or stack | | README |
| D-002 | How it starts | Accepted | Offer once when planning starts, then lead the inception | owner, 2026-12-13 (#4) | SessionStart hook prints the offer outside kit projects | | skills/new-project |
| D-003 | Lessons improver | Accepted | Opt-in; global + per-project lessons; one background `claude -p` (Sonnet) per session of 3+ prompts | owner, 2026-12-13 (#4) | Replaces the earlier standalone hooks | | improver/README.md |
| D-004 | Task executor | Rejected | No autonomous executor in the kit; the improver only | owner, 2026-12-13 | | | |
| D-005 | Registry | Accepted | One Markdown table per machine, importable from `~/.claude/CLAUDE.md` | owner, 2026-12-13 | Paths differ per machine | | |
| D-006 | Dashboard | Accepted | Read-only static site built from the registry; localhost in the plugin, same build script for a hosted hub | owner, 2026-12-13 (#5) | Never writes to a project; escapes all Markdown | | dashboard/ |
| D-007 | Project system | Accepted | Run this repo on its own kit | owner, 2026-12-13 | Dogfooding | | |
