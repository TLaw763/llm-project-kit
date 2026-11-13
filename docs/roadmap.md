# Roadmap

Phases run in order. A phase ends when its **exit gate** is met and the owner accepts it. Record the evidence with `templates/phase-gate.md` in `phases/`. The assistant doesn't start the next phase's work until the gate is accepted. If the owner wants to skip ahead, record that as a decision.

The phases below are a sensible default for an Archicad add-on. Adjust them at bootstrap.

## Phase 0: Setup and feasibility
**Goal:** prove the toolchain works and the core idea is possible with the Archicad API, before investing in features.
- Toolchain verified, `context/environment.md` filled in (T-002)
- "Hello world" add-on built from the CMake template and loaded in the target Archicad version (T-003)
- API spike: the one or two riskiest API calls the feature depends on, proven in a throwaway branch
- D-001 to D-007 accepted

**Exit gate:** the add-on loads in every target version and platform; the risky API calls are shown to work (or an alternative is chosen); the decisions are recorded.

## Phase 1: Minimum useful version
**Goal:** the smallest version that does the core job for the owner.
- Core capability (from `product-scope.md` items 1–N) behind one menu command
- Unit tests for the core logic; integration test through a JSON add-on command
- Manual checklist passed in Archicad

**Exit gate:** the owner uses it on a copy of a real project and confirms it does the job; tests are green.

## Phase 2: Hardening and beta
**Goal:** safe for other people to use.
- Undo/redo, error messages, edge cases (empty selection, locked layers, teamwork/BIMcloud reservation if relevant, units and locale)
- All target versions and platforms built and tested
- Installation instructions; D-008 (distribution) decided

**Exit gate:** beta users (or the owner across several projects) report no blocking issues; D-008 accepted.

## Phase 3: Release and distribution
**Goal:** others can install and update it.
- Versioned releases built from tags, with notes
- Packaging per D-008 (zip, installer, signing, store listing)
- Support and update process documented

**Exit gate:** the first public or office release is published and installable from scratch by someone else.
