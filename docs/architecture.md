# Architecture

> The first version is drafted at the bootstrap session, after D-001 to D-006. Update it in the same PR as any structural change.

## Recommended shape for a C++ add-on

The main idea: keep as much logic as possible out of Archicad API calls, so it can be unit-tested without Archicad running.

```
src/
  core/        Plain C++: rules, calculations, data transforms. No Archicad headers.
               → unit-tested with CTest + Catch2/GoogleTest, runs anywhere, runs in CI.
  adapter/     The only code that calls the Archicad API: reads elements and properties,
               writes changes inside undoable commands, and converts API types ⇄ core types.
  addon/       Entry points: registration, menu commands, JSON add-on commands (used
               for integration tests and automation), and lifecycle.
  ui/          Dialogs and palettes (Archicad DG resources, or a web palette; see D-011 if needed).
resources/     .grc resource files, localisation, icons.
tests/
  unit/        Tests for core/
  integration/ Python scripts that drive Archicad through the JSON API (needs Archicad running)
  fixtures/    Small .pln/.tpl test projects (copies, never real work; R-002)
  manual/      Manual test checklists per feature (from docs/templates/manual-test.md)
```

**What this gives you:** most bugs are caught by fast unit tests the assistant can run alone, and the Archicad-dependent surface stays thin. **The cost:** some translation code between API types and core types. It's worth it once the logic is more than trivial.

## Components
_Fill in: what each part does and how data flows between them (selection → adapter → core → adapter → undoable change)._

## Archicad integration points
_Menus, commands, notifications or events, property and classification use, JSON add-on commands, dialogs._

## Data
_Does the add-on store anything? In the project file (add-on objects or properties), in preferences, or externally?_

## Versions and architectures
_How differences between Archicad versions (and arm64 / x86_64 if universal) are handled (`#if` on the API version, separate builds, CMake options)._
