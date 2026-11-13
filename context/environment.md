# Environment (machine facts)

Facts the assistant needs to build, test and run things on each machine. **No secrets.** No passwords, licence keys, tokens or serial numbers. Note *where* a secret lives (for example "Developer ID certificate is in the login keychain"), never its value.

The assistant fills this in during the bootstrap session by running the check commands in `docs/setup/04-first-session.md`, and updates it whenever something changes.

---

## Machine: _Apple Silicon laptop (`hostname` output)_

| Item | Value | Checked |
|---|---|---|
| macOS version + chip | _e.g. macOS 15.1, Apple M2 (`sw_vers`, `uname -m`)_ | _date_ |
| Archicad version(s) installed + build | _e.g. Archicad 28 (build 4001), language INT_ | |
| Archicad install path | | |
| API DevKit version(s) + path | | |
| Xcode + command-line tools | _e.g. Xcode 16.x (`xcodebuild -version`)_ | |
| CMake | | |
| Python + `archicad` package | | |
| Git / Homebrew | | |
| GitHub CLI + signed-in account | _account name only_ | |
| Assistant tool + version | _e.g. Claude desktop app / Claude Code 2.x_ | |
| Archicad add-on folder / how add-ons are loaded | | |
| Archicad JSON API port | _usually starts at 19723: confirm_ | |
| Where test fixture projects live | `tests/fixtures/` | |
| Where the owner's real projects live (read-only, see R-002) | | |

## Machine: _iMac Pro 27" (Intel), if used: see D-003 / D-009_

| Item | Value | Checked |
|---|---|---|
| macOS version (max it can run) | | |
| Chip | `x86_64` (Intel Xeon) | |
| Archicad version(s) installed + build | | |
| Xcode + command-line tools | | |
| Homebrew prefix | `/usr/local` (Intel) | |
| Role | _Intel test machine / always-on project machine_ | |

## Other machines
_Add a section per machine (Mac mini, server) if the project is used from more than one. See `docs/setup/05-server-option.md`._
