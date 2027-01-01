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
| D-008 | Session scope | Accepted | One outcome per session; new topics are logged, handed over and offered as a new session | owner, 2026-12-25: "I would like for each session to solely focus on a single task" | More sessions to track; handoffs matter more ("that is the intention"); an instruction, not a lock | The rule gets in the way of small tasks | [T-004 plan](archive/T-004-one-outcome-sessions-plan.md) |
| D-009 | Choosing the next task | Accepted | Priority and urgency stored, score computed by a script, fixed tie-breaks, one optional pin | owner, 2026-12-25: "there will always be only one ranked 1 task" | Tracker gains columns; rank is never stored | Scores keep picking the wrong task | [T-004 plan](archive/T-004-one-outcome-sessions-plan.md) |
| D-010 | Finished task notes | Accepted | Move to `docs/archive/`; pickup reads only the chosen task's note | owner, 2026-12-25: "add them to an archived folder in order to preserve the history for future reference" | Nothing is deleted; links must be fixed on move | | [T-004 plan](archive/T-004-one-outcome-sessions-plan.md) |
| D-011 | Reassessment | Accepted | An agent task run from a short prompt the owner pastes; the dashboard only copies the prompt | owner, 2026-12-25: "instead of running a script, give a short prompt for the user to run the reassess part of the skill" | No local server or Apply button; D-006 stands; works in any assistant | | T-006, T-007 |
| D-012 | T-004 details: due dates, claims, limits | Accepted | Due within 3 days counts as "now", within 14 as "soon"; `Both` tasks can be picked, `Owner`, `review` and `owner-test` can't; 8 KB for a task note and for the handoff; new archives go to `docs/archive/`; tab-separated output, one script for the kit and the dashboard; a git branch with the task's number claims it, and your own branch's task comes first; "Needs" takes tasks, decisions, start dates and machines; the task reminder is on by default | owner, 2026-12-25: "yes to all, go ahead and build it" | A leftover branch keeps its task claimed; the script names the branch | A leftover branch hides a task, or 8 KB is too tight | [T-004 plan](archive/T-004-one-outcome-sessions-plan.md) |
| D-013 | T-005: how projects on the kit are updated | Accepted | Three-way merge against the released files; version in `.project-kit`; one branch and PR per project, from a temporary worktree; unknown statuses are asked about; the old handoff is archived and the assistant writes the new one | owner, 2026-12-25: "yes to all, and run the preview on my real projects" | The plugin carries every released version of its files; each release adds to them | Merges conflict often | [T-005 plan](archive/T-005-update-command-plan.md) |
| D-014 | Approvals | Accepted | An agreed plan is the go for all of its merges; releases wait for one wrap-up; the "ask" permission stays for tags, releases, deploys and system installs | owner, 2026-12-28: "after a plan has been completely spoken through and agreed on", "I can then leave you to implement without my need to approve everything"; "For production lets let it wait for the wrap-up" | Extends D-008: a plan is one outcome. More lands before the owner looks, so plans carry a wrap-up list | Something lands on `main` that the owner would have stopped | AGENTS.md §5 |
| D-015 | Delegation, models and effort | Accepted | Direct work is the default; three modes; model tiers with the lowest suitable effort, named in every delegation; flagship only for high-risk work; independent review whenever delegates are used; usage checked afterwards only | owner, 2027-01-01: "Can you implement this into the skill when orchestration come into play", with a written policy | One policy file in every project plus a thin `orchestrate` skill. Instructions only, nothing enforces it. Adds stop points to D-014. D-004 stands: no executor | Model names change, or a usage review shows agents ignoring it | [policy](process/orchestration.md) |
| D-018 | Delegation limits an owner can change | Proposed | D-015's limits stay the defaults. Three of them (a provider runs out, effort above medium, a second round of corrections) can be changed with one "Delegation limits" rule, which can also hold a standing yes to parallel delegates. For everyone: no work to a provider that is signed out or out of allowance; after two failed attempts a fresh diagnosis, one more try, then the owner; a Gemini column | not decided yet (proposed 2027-01-01) | Amends D-015 if accepted. An owner who states nothing keeps the same three limits. Still instructions only | Owners ask to change other limits too | [policy](process/orchestration.md) |
