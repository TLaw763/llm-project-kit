# Manual test: <feature> (PR #N)

- **Archicad version and build:** <!-- from Help → About -->
- **OS:**
- **Fixture:** `tests/fixtures/<file>.pln` (a copy, never a real project)
- **Add-on build:** <!-- commit SHA or PR build -->

| # | Step | Expected | Result (✅ / ❌ + note) |
|---|---|---|---|
| 1 | Open the fixture; check the add-on is listed in Options → Add-On Manager | Listed, no load error | |
| 2 | | | |
| 3 | Undo (Ctrl/Cmd+Z) after the command | The whole change reverts in one step | |
| 4 | Run with nothing selected | A clear message, no crash | |
| 5 | | | |

**Notes or screenshots:**

**Owner's verdict:** <!-- "pass, merge" / "fail: …" -->
