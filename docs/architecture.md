# Architecture

See the README's "Repo layout". In short: `skills/new-project/` (SKILL.md, `scaffold.sh`, `registry.sh`, `collaborators.sh`, `template/` copied into projects), `skills/projects/` (overview skill), `skills/update-project/`, `hooks/` (SessionStart offer + lessons, SessionEnd improver), `improver/` (reflect worker), `dashboard/` (build script + viewer), `tests/smoke.sh`.

`skills/update-project/update.py` updates projects already on the kit (D-013). It reads the project's main branch from git, works out a plan, and `apply` writes it in a new worktree. `skills/new-project/history/<version>/` holds the template files that changed in that version, because an installed plugin has no git history to merge from. **Releasing:** when a template file changes, raise the version in `.claude-plugin/plugin.json` and this repo's `.project-kit`, then run `python3 skills/update-project/update.py snapshot`. `tests/update.sh` fails if that was forgotten. Never edit the folder of a released version.

The root `AGENTS.md`, `context/` and `docs/` belong to this repo as a kit project; `skills/new-project/template/` is what other projects get. Files that exist in both (scripts, hooks, commands, process docs, `AGENTS.md`) are copies: change both.

`scripts/next-task.sh` is the only implementation of the ranking (D-009). `--tsv` is its machine-readable output and `--root` points it at another project; `registry.sh status` uses the template's copy that way, and the dashboard will too (T-007). It reads the tracker, the register's statuses and the git branch names, and writes nothing. `scripts/archive.sh` moves a finished task's files and rewrites the links; it works everything out before changing a file.
