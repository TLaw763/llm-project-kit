# Testing and verification

Archicad can't run headless, so the assistant can't fully test the add-on by itself. This doc defines what it *can* verify alone, what needs the owner, and how results are reported, so "it works" always means the same thing.

## Layers

| Layer | What | Who runs it | Needs Archicad | When |
|---|---|---|---|---|
| 1. Build | Compile every config, target AC version and Mac architecture (D-003) buildable on this machine; no new warnings | AI | No | Every commit |
| 2. Unit | Tests for `src/core/` via CTest (Catch2 or GoogleTest) | AI (+ CI) | No | Every commit |
| 3. Integration | Python scripts in `tests/integration/` call Archicad's JSON API, including the add-on's own JSON commands, against a fixture project | AI, once the owner has Archicad open | **Yes, running** | Every PR that touches `adapter/`, `addon/` or behaviour |
| 4. Manual | Checklist in the PR (from `docs/templates/manual-test.md`): menus, dialogs, undo, visual results | Owner | Yes | Every PR with user-visible change (on the laptop); every release, per AC version and per architecture in D-003 (x86_64 on the iMac Pro) |

## Making layer 3 possible

Archicad exposes a JSON command interface on `localhost` while it runs, and the `archicad` Python package wraps it. An add-on can **register its own JSON commands**, so a test script can tell the add-on "run feature X on these elements" and check the result through the API. This is how the assistant gets close to automated end-to-end tests. Plan it into the architecture from Phase 0 (D-006). Check the exact API (registration functions, port, supported versions) against the DevKit for your version; see `docs/archicad/README.md`.

Before running layer 3, the assistant asks:
> "Integration tests need Archicad open on `tests/fixtures/<file>.pln` (a copy, not real work). Is it open?"

It never points tests at a real project (R-002).

## Fixtures

- Small, purpose-built `.pln` (or `.tpl`) files in `tests/fixtures/`, each described in `tests/fixtures/README.md`: what's in it, which AC version saved it, and which tests use it.
- Archicad files are binary and can be large. Keep them minimal, and consider Git LFS if they exceed a few MB (the LFS free quota is small).
- A project saved in a newer AC version usually can't be opened in an older one. Keep one fixture per oldest target version, or note the version.

## Reporting results (in the PR and the handoff)

```
Verification
- Build: AC 28 macOS arm64 Debug + Release ✅ (0 warnings)
- Unit: 31/31 passed (ctest output in the CI log)
- Integration: 4/4 passed against walls-basic.pln, AC 28.0.1 (4001), run 2026-11-20 14:05 SAST
- Manual: ⏳ owner to run the checklist below
- Not covered: x86_64 (D-003: Intel passes on the iMac Pro at releases only), AC 27 (not installed on this Mac)
```

Rules:
- Quote real output. Never paraphrase a failure as a pass.
- Say what *wasn't* covered and why.
- "Works in Archicad" requires layer 3 or 4 to have actually run, with the AC version and build noted.
- When the owner reports a manual test result, record it in the PR (a comment) and the handoff, in their words.

## When something fails that the assistant can't reproduce

Ask the owner for:
1. The Archicad version and build (Archicad → About Archicad), the macOS version, and whether it's an Apple Silicon or Intel Mac.
2. The exact steps, starting from opening which file.
3. A screenshot of any error, and the Archicad report or log if one appeared.

Write the reproduction steps into the tracker item before fixing. Add a gotcha if the cause was surprising.
