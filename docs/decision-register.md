# Decision register

One row per decision. This is the project's memory of *why*. Read it at the start of every session; check it before suggesting anything that might contradict a past choice.

## How to use

- **Status:** `Open` (needs deciding) · `Proposed` (assistant's recommendation, not yet accepted) · `Accepted` · `Deferred` (on purpose, with a revisit trigger) · `Superseded by D-NNN` · `Amended` (keep the old text and add the amendment with its date).
- **Proposed is not permission.** Don't build on a decision until it's `Accepted`.
- **Owner's words:** record a short quote of what the owner said when deciding, with the date.
- **Consequences:** what the choice results in. What it enables, what it rules out, its cost to reverse, and which phases or files it affects.
- **Revisit when:** the concrete trigger that should reopen it (for example "a Mac user asks", "AC 30 ships").
- Big or hard-to-reverse decisions also get an ADR in `adrs/`; link it in the last column.
- Never delete a row. Supersede or amend it.

The starter decisions D-001 to D-010 are typical for an Archicad add-on. Options, recommendations and consequences for each are in [archicad/key-decisions.md](archicad/key-decisions.md). Decide them at the bootstrap session; change or drop any that don't apply.

## Register

| ID | Decision | Status | Chosen option | Owner's words (date) | Consequences | Revisit when | ADR / link |
|---|---|---|---|---|---|---|---|
| D-001 | Type of extension: C++ add-on, Python/JSON automation, GDL objects, or a mix | Open | | | | | [key-decisions](archicad/key-decisions.md#d-001) |
| D-002 | Target Archicad version(s) | Open | | | | | [key-decisions](archicad/key-decisions.md#d-002) |
| D-003 | Mac architectures: Apple Silicon only, or universal (arm64 + x86_64) with the Intel iMac Pro as test machine. Platform is macOS only | Open | | | | | [key-decisions](archicad/key-decisions.md#d-003) |
| D-004 | Repo layout: docs and code in one repo, or split | Proposed | One repo | | | | [key-decisions](archicad/key-decisions.md#d-004) |
| D-005 | Build system | Proposed | Graphisoft's CMake add-on template | | | | [key-decisions](archicad/key-decisions.md#d-005) |
| D-006 | Testing strategy | Proposed | Testable core library + JSON API integration tests + manual checklist | | | | [key-decisions](archicad/key-decisions.md#d-006) |
| D-007 | Where work items are tracked | Proposed | `docs/tracker.md` is canonical | | | | [key-decisions](archicad/key-decisions.md#d-007) |
| D-008 | Distribution and licensing model | Deferred | decide before Phase 3 | | | Phase 2 exit | [key-decisions](archicad/key-decisions.md#d-008) |
| D-009 | Where the assistant runs (laptop, second machine, server) | Proposed | Laptop only | | | Owner wants to work from more than one machine | [05-server-option](setup/05-server-option.md) |
| D-010 | Assistant tool and permission mode | Proposed | Claude Code (desktop app), `acceptEdits` + allowlist | | | | [02-llm-tool](setup/02-llm-tool-and-permissions.md) |
