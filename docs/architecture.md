# Architecture

See the README's "Repo layout". In short: `skills/new-project/` (SKILL.md, `scaffold.sh`, `registry.sh`, `template/` copied into projects), `skills/projects/` (overview skill), `hooks/` (SessionStart offer + lessons, SessionEnd improver), `improver/` (reflect worker), `dashboard/` (build script + viewer), `tests/smoke.sh`.

The root `AGENTS.md`, `context/` and `docs/` belong to this repo as a kit project; `skills/new-project/template/` is what other projects get. Files that exist in both (scripts, hooks, commands, process docs, `AGENTS.md`) are copies: change both.

`scripts/next-task.sh` is the only implementation of the ranking (D-009). `--tsv` is its machine-readable output and `--root` points it at another project; `registry.sh status` uses the template's copy that way, and the dashboard will too (T-007). It reads the tracker, the register's statuses and the git branch names, and writes nothing. `scripts/archive.sh` moves a finished task's files and rewrites the links; it works everything out before changing a file.
