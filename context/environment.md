# Environment (machine facts)

Facts the assistant needs to build, test and run things on each machine. **No secrets.** No passwords, keys, tokens or serial numbers. Note *where* a secret lives (for example "API key is in `.env.local`, copied by the owner"), never its value.

The assistant fills this in during the bootstrap session with read-only version checks, and updates it whenever something changes.

---

## Machine: development laptop (Fedora 45)

| Item | Value | Checked |
|---|---|---|
| Shell tools | bash, git, gh, python3, node (for the media script only) | 2026-12-13 |
| shellcheck | not installed locally; CI runs it | 2026-12-13 |

## Machine: iMac server

| Item | Value | Checked |
|---|---|---|
| Plugin | 1.3.0, user scope; updated by the owner | 2026-12-25 |
| Tests | `tests/smoke.sh` from the marketplace clone: `smoke: all good` (run by the owner) | 2026-12-25 |
| Operating system | not confirmed; the shell prompt looks like Linux, so this doesn't count as the macOS test (T-003). `uname -s` settles it | 2026-12-25 |

## Commands

| What | Command | Notes |
|---|---|---|
| Test | `bash tests/smoke.sh` | scaffolds a project, runs the hooks, improver and dashboard |
| Dashboard | `bash dashboard/dashboard.sh serve` | http://127.0.0.1:8765 |
| Release | bump `.claude-plugin/plugin.json` and `marketplace.json`, merge, then `claude plugin update project-kit@llm-project-kit` | |
