# Starter decisions for an Archicad add-on

The assistant walks through these with the owner at the bootstrap session using the decision format in `docs/process/decisions.md`. Each one has a recommendation that's a reasonable default for a solo developer building their first add-on. The owner may choose differently. Whatever is chosen goes into `docs/decision-register.md` with the owner's words.

---

## D-001: Type of extension {#d-001}

**Question:** C++ add-on, Python/JSON automation, GDL objects, or a mix?

| Option | Results in | Cost to reverse |
|---|---|---|
| A. C++ add-on | Full native integration (menus, dialogs, events). Must be built per AC version and platform; C++ toolchain on each build machine. | High: the core of the project |
| B. Python/JSON scripts only | Fast to write and easy for the assistant to test; no compile step. Limited to what the JSON API exposes; Archicad must be running; no native UI | Medium: the logic ports, the integration doesn't |
| C. C++ add-on + JSON commands + Python tests | Native features *and* scriptable automated tests. Two languages | High |

**Recommendation:** **C** if the feature needs anything native (UI, events, operations the JSON API lacks). Otherwise **B** first: prove the value in Python, then move to C++ only for what Python can't do. Check the feature list against what the JSON API offers before choosing.

---

## D-002: Target Archicad version(s) {#d-002}

**Question:** Which Archicad major versions must the add-on support?

| Option | Results in | Cost to reverse |
|---|---|---|
| A. One version: the one installed and used now | One DevKit, one toolchain, one test pass. Users on other versions can't use it | Low: adding versions later is extra work, not rework, *if* version-specific code stays in `adapter/` |
| B. Current + previous version | Two builds; `#if`s or wrappers where the API differs; two test passes per release; both versions installed for testing | Medium |
| C. Three or more versions | A multiplying test matrix; older toolchains to keep working | High ongoing cost |

**Recommendation:** **A** for Phases 0 and 1. Keep all API calls in `adapter/` so adding a version later is contained. Revisit at the Phase 2 entry, or when a real user needs another version.

---

## D-003: Mac architectures {#d-003}

**Platform is macOS only** (the owner works on macOS; Windows is out of scope). The open question is which Mac architectures the add-on supports.

**Machines available:** an Apple Silicon laptop (arm64, the daily machine) and a 27" Intel iMac Pro (x86_64). See `docs/setup/05-server-option.md`.

| Option | Results in | Cost to reverse |
|---|---|---|
| A. Apple Silicon (arm64) only | One architecture to build and test, all on the laptop. Intel Mac users can't load it | Low, *if* the build is set up so adding x86_64 is a CMake setting, and no code assumes arm64 |
| B. Universal (arm64 + x86_64 in one bundle), Intel tested at milestones | One download works on every Mac. Compiled on the laptop; the iMac Pro runs an Intel test pass at phase gates and releases, not every PR | Low to medium |
| C. Universal, Intel tested on every PR | Same as B, but each PR waits for an iMac Pro session. Catches Intel-only bugs early, at the cost of speed | Medium |

**Recommendation:** **A** for Phase 0 and the start of Phase 1, but **configure the build so universal is one switch** (for example `CMAKE_OSX_ARCHITECTURES`) and build universal now and then to keep it compiling. Move to **B** at the Phase 2 entry, or as soon as an Intel user (an office colleague, a tester) needs it. Use the iMac Pro for the Intel passes.

**Check before deciding, and record the answers:**
- Does the API DevKit for each target Archicad version (D-002) support both arm64 and x86_64? Does Graphisoft still ship that Archicad version for Intel?
- Can the iMac Pro run a macOS that the target Archicad versions and the DevKit's Xcode support? If not, it can't test that version, and B or C needs another Intel Mac or must be dropped.
- Run `lipo -info` on the built binary to confirm what a build contains. Don't trust the build settings alone.

---

## D-004: Repo layout {#d-004}

**Question:** Keep the project docs (this kit) and the add-on code in one repo, or split them?

| Option | Results in | Cost to reverse |
|---|---|---|
| A. One repo (docs + code) | One clone, one place for context; every PR can update code and docs together; the assistant always sees both | Low |
| B. Split: docs repo + code repo(s) | Makes sense with several codebases sharing one plan; adds cross-repo bookkeeping | Medium |

**Recommendation:** **A.** Split only if a second, independent codebase appears (for example a web licensing service).

---

## D-005: Build system {#d-005}

| Option | Results in | Cost to reverse |
|---|---|---|
| A. Graphisoft's CMake add-on template | A standard structure; builds from the command line; scriptable by the assistant and CI; generates an Xcode project when you want to debug in Xcode | Medium |
| B. Hand-made Xcode project from DevKit examples | Familiar if the owner already works this way; harder for the assistant and CI to drive (`xcodebuild` works, but editing project files is fragile) | Medium |

**Recommendation:** **A.** The assistant can build from the command line (`cmake --build`) without clicking through an IDE, which is the single biggest factor in how much it can verify on its own.

---

## D-006: Testing strategy {#d-006}

**Recommendation:** the four layers in `docs/process/testing-and-verification.md`: a **testable core library** with no Archicad calls, **JSON-command integration tests**, and a **manual checklist** per PR. This shapes the architecture from day one (`src/core` vs `src/adapter`). Retrofitting it later is costly, so decide it before Phase 1 code.

**If the owner chooses manual testing only:** every PR needs an Archicad session from the owner before it can merge, and the assistant can't catch regressions by itself. That's workable for a small add-on but slows everything down.

---

## D-007: Where work items are tracked {#d-007}

| Option | Results in | Cost to reverse |
|---|---|---|
| A. `docs/tracker.md` | Works offline and with any assistant; read every session at no cost; versioned with the code | Low |
| B. GitHub Issues + a Project board | A nicer UI and mobile access; the assistant must call `gh` each session to read it; harder for some tools | Low |
| C. Both | Risk of two sources disagreeing | n/a |

**Recommendation:** **A**, optionally mirroring larger items to Issues *by link only* (the tracker stays canonical).

---

## D-008: Distribution and licensing (deferred to Phase 2 exit) {#d-008}

Questions to answer before Phase 3: free or paid? Office-only or public? How users install it (zip, installer, Graphisoft's add-on channels)? Code signing and notarisation for macOS (needs a paid Apple Developer account; certificates cost money, R-003)? Licence checks? Update notifications?

**Recommendation:** defer. Record the default meanwhile: "zip of the add-on + install instructions, for the owner and named testers only".

---

## D-009: Where the assistant runs

See `docs/setup/05-server-option.md`. **Recommendation:** laptop only for now. Add the Intel iMac Pro as a test machine when D-003 moves to universal.

## D-010: Assistant tool and permission mode

See `docs/setup/02-llm-tool-and-permissions.md`. **Recommendation:** Claude Code in the Claude desktop app (a GUI), with the project's allowlist and `acceptEdits` mode.

---

## Likely next decisions (add as they arise)

- **D-011 UI technology:** Archicad-native dialogs from resources, or a web-based palette if the DevKit version supports one. This affects look, effort and testability.
- **D-012 Settings storage:** in the project file or per-user (worked example in `docs/process/decisions.md`).
- **D-013 Teamwork support:** whether to handle element reservation in BIMcloud/Teamwork projects.
- **D-014 Units and locale:** metric only, or also imperial; which UI languages.
