# Archicad add-on notes

> **For the assistant:** Archicad's API is niche and changes with every major version, so your training data on it is thin and may be wrong. Treat this page as orientation, not truth. Before writing or advising on API code, check:
> 1. the **installed API DevKit** for the target version: its headers (`ACAPinc.h` and friends), examples and documentation;
> 2. the official docs below, for the matching version;
> 3. `context/environment.md` (what's installed) and `context/gotchas.md` (what bit us before).
>
> If a function, struct or constant isn't in the headers for that version, **it doesn't exist there**. Don't invent API calls. When you confirm or correct something on this page, edit the page and date the change.

## Ways to extend Archicad (decide in D-001)

| Approach | What it is | Good for | Limits |
|---|---|---|---|
| **C++ add-on** (API DevKit) | A native plugin (a `.bundle` on macOS) loaded by Archicad | Full access: menus, dialogs, element creation and editing, events, custom JSON commands | Must be built per Archicad major version; arm64 and/or x86_64 (D-003); Xcode needed |
| **Python / JSON API automation** | Scripts talking to a running Archicad over a local JSON interface (`archicad` package on PyPI) | Batch reads and edits, reports, automation, tests | Covers fewer operations than C++; Archicad must be running; not a UI inside Archicad by itself |
| **GDL objects** | Parametric library parts scripted in GDL | Smart objects, custom parametric elements | Not a general automation tool |
| **Mix** | C++ add-on exposing JSON commands + Python scripts | Native features, plus scriptable tests and automation | Two languages to maintain |

## C++ add-on essentials (verify per version)

- **The DevKit matches Archicad's major version.** An add-on built with the AC 27 DevKit is for AC 27. Supporting several versions means several builds (D-002).
- **Toolchain per version:** each DevKit requires a specific Xcode (and macOS SDK) version. Use the one stated in that DevKit's (or the CMake template's) README. A newer Xcode isn't automatically fine. Older Xcodes can be installed side by side from developer.apple.com and selected with `xcode-select` or `DEVELOPER_DIR`.
- **Architectures:** Archicad on Apple Silicon runs natively as arm64, and the add-on's architecture must match Archicad's. Check which architectures the DevKit supports for the version, and whether to build arm64 only or universal (arm64 + x86_64) (D-003). `lipo -info` on the binary inside the bundle shows what was built.
- **Gatekeeper / quarantine:** an unsigned bundle downloaded or unzipped from the internet may be quarantined and refuse to load on someone else's Mac. Locally built bundles normally aren't. Check, and record what works, before giving builds to testers (`xattr -l`; signing and notarisation in D-008).
- **Starting point:** Graphisoft publishes a CMake-based add-on template on GitHub (search "archicad-addon-cmake" under the GRAPHISOFT organisation). It sets up the project, resources and the DevKit download. D-005 recommends starting from it.
- **Resources:** UI strings, dialogs, icons and menu definitions live in `.grc` resource files, compiled by Graphisoft's resource compiler during the build. Localisation happens through resources.
- **Identity (MDID):** an add-on has a developer ID and a local ID. Check the current Graphisoft rules on registering an MDID, and on whether and how unregistered add-ons load (for example in a demo or development mode). Record what you find in `gotchas.md`.
- **Loading for development:** through Archicad's Add-On Manager (Options menu). Note in `context/environment.md` the exact steps that work on the owner's machine.
- **Undo:** changes to the model should run inside the API's undoable command scope, so one user action is one undo step.
- **Teamwork/BIMcloud:** if users work in Teamwork projects, editing elements needs reservation. Decide early whether to support it.

## JSON / Python API essentials (verify per version)

- When Archicad runs, it listens on `localhost`. The port range starts around **19723**; each running instance takes the next free port.
- `pip install archicad` gives a Python wrapper (`from archicad import ACConnection`).
- Built-in commands cover a lot: element listing, properties, classifications, and more each version. The **add-on can register custom commands** callable through the same interface. That's what makes layer 3 integration tests possible (`docs/process/testing-and-verification.md`).
- Archicad also has a Python palette for running scripts inside the GUI.

## Official resources (confirm the URLs still resolve; add what you find)

- Graphisoft Archicad API / developer pages: search "Archicad API Development Kit" on graphisoft.com
- API DevKit documentation (version-specific): linked from the developer pages and shipped with the DevKit
- Graphisoft's GitHub organisation: `github.com/GRAPHISOFT` (the CMake add-on template, examples)
- Archicad Python / JSON API: the `archicad` package on PyPI and its linked docs
- Graphisoft Community → Archicad developer forum, for undocumented behaviour

## Version matrix (fill in per D-002 / D-003)

| Archicad | DevKit | Xcode / SDK | Architectures | Built here? | Tested here? |
|---|---|---|---|---|---|
| | | | | | |
