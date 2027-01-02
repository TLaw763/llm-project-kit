# Environment (machine facts)

Facts the assistant needs to build, test and run things on each machine. **No secrets.** No passwords, keys, tokens or serial numbers. Note *where* a secret lives (for example "API key is in `.env.local`, copied by the owner"), never its value.

The assistant fills this in during the bootstrap session with read-only version checks, and updates it whenever something changes.

---

The owner uses no macOS machine (2026-12-25: "I am not using macos on any of my machines right now"). macOS support is for other users of the kit and is untested there (T-003).

## Machine: development laptop (Fedora 45)

| Item | Value | Checked |
|---|---|---|
| Shell tools | bash, git, gh, python3 | 2026-12-13 |
| Dashboard theme | the Enigmic colours, in `~/.claude/project-kit/dashboard-theme.css` | 2027-01-02 |
| node | not installed: CI runs `tests/map.test.cjs` | 2027-01-02 |
| shellcheck | not installed locally; CI runs it | 2026-12-13 |

## Machine: iMac server

| Item | Value | Checked |
|---|---|---|
| Plugin | 1.10.0, user scope, under the `dev` login; updated over SSH (host alias `imac-dev`) | 2027-01-02 |
| Tests | `tests/smoke.sh` from the marketplace clone: `smoke: all good` (run by the owner) | 2026-12-25 |
| Operating system | Linux (`uname -s`, run by the owner) | 2026-12-25 |

## Commands

| What | Command | Notes |
|---|---|---|
| Test | `bash tests/smoke.sh` | scaffolds a project, runs the hooks, improver and dashboard |
| Dashboard | `bash dashboard/dashboard.sh serve` | http://127.0.0.1:8765 |
| Release | bump `.claude-plugin/plugin.json` and `marketplace.json`, merge, then `claude plugin update project-kit@llm-project-kit` | |
