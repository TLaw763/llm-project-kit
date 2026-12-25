# Slice plan: T-005 Update command for projects already on the kit

- **Tracker item / phase:** T-005 · Rollout and dogfooding
- **Decisions it depends on:** D-013 (Accepted 2026-12-25: the choices below). Builds on D-008 to D-010 and D-012.
- **Branch:** `feat/T-005-update-command`
- **Written:** 2026-12-25. Approved by the owner the same day: "yes to all, and run the preview on my real projects".

## Behaviour
- **Before:** a project keeps the kit files it was created with. `scaffold.sh` only adds missing files, so running it again gives half an update. Nothing records which version a project is on.
- **After:** in a project, "update this project to the latest kit" shows what would change, then prepares the update on its own branch and opens a PR. The project's own edits are kept, its tracker has the new columns, and `.project-kit` records the version. "Update all my projects" does the same for each registered project, one PR each. Nothing is merged by the command.

## Choices for the owner (D-013)

1. **Telling the owner's edits from old kit files: compare with every released version, and merge three ways.** The plugin ships the released versions of each kit file. A file that matches a release is replaced. An edited file gets a three-way merge (`git merge-file`): the kit's changes are added and the project's edits stay. When both changed the same lines, the command marks the conflict and reports it; the assistant resolves it and lists it in the PR. The alternative, reporting edited files without merging, is simpler but leaves hand work in every project.
2. **Where the version lives: a small `.project-kit` file in the project's root** (version, project name, date), written by `scaffold.sh` and the update. A line in `PROJECT_STATUS.md` would be more visible, but that file is rewritten often and the line would get lost.
3. **How changes arrive: a branch and a PR per project, built in a temporary worktree from `origin/main`.** The project's checkout isn't touched, so uncommitted work or another branch there doesn't matter. Without a remote, it leaves a local branch and gives the merge command.
4. **Unknown tracker statuses: stop and ask.** The command lists each unknown status; the assistant suggests a mapping (`--status planned=todo`) and the owner confirms it once per project. Nothing is guessed.
5. **The old handoff: archive it word for word, then the assistant writes the short summary.** Moving text into a summary and task notes takes judgement, so a script doesn't do it. The PR shows both.

Decided without asking, because the repo or a convention answers it:
- Python 3 with the standard library, like the dashboard. JSON and table edits are safer there than in awk, and it avoids the bash 3.2 and awk differences. It must run on Python 3.9 (macOS).
- The released versions ship inside the plugin. An installed plugin has no git history to read.
- `Urgency` stays empty on converted rows (it counts as `whenever`). Setting it is triage, and T-006 covers that.
- Version 1.4.0.

## Changes
| Area | Files or components | What changes |
|---|---|---|
| Update script | `skills/update-project/update.py` (new) | `plan` (default, read-only) lists each file as add, replace, merge, conflict, keep or removed by the project; `apply` makes the branch and worktree and writes the changes there. It never commits, pushes or merges |
| Skill | `skills/update-project/SKILL.md` (new) | Runs plan, asks about statuses, applies, resolves conflicts, rewrites the handoff, runs `check-context.sh`, opens the PR. One project or all registered ones |
| Released files | `skills/new-project/history/<version>/<path>` (new) | Every released version of each kit file, 1.0.0 to now, stored only when it changed |
| Scaffold | `scaffold.sh` | Writes `.project-kit` |
| Overview | `registry.sh status` | One line per project: its kit version, and whether a newer one is installed |
| Tests | `tests/update.sh` (new), run by `smoke.sh` | See the verification plan |
| Docs | `README.md`, `docs/architecture.md`, `docs/roadmap.md`, `projects` and `new-project` skills | Describe the command, and the release step that adds to `history/` |

What happens to each kind of file:
- **Kit files** (`AGENTS.md`, `CLAUDE.md`, `.claude/`, `scripts/`, `docs/process/`, `docs/templates/`, folder READMEs, `.github/`, `.gitignore`, `.gitattributes`): added, replaced or merged. A kit file the project deleted stays deleted and is reported.
- **`.claude/settings.json`**: merged as JSON. Kit entries are added, the project's own entries stay.
- **`docs/tracker.md`**: Urgency, Due, Needs, Branch and the Pin line are added; extra columns stay; "How to use" is merged; done rows still under Active move to Done with the kit's `archive.sh` (which also archives their notes and plans), dated from the status or from git history.
- **The project's own files** (`README.md`, `PROJECT_STATUS.md`, `context/`, decision register, scope, architecture, roadmap): not changed by the script. Missing ones are added.

## Checks
- Data or schema changes, and migration of existing data: the tracker's columns. Every row and cell from before must still be there; the command compares them and stops if one is lost.
- Security (auth, input, secrets): never reads `.env` files; writes only inside its worktree; refuses symlinks that leave the project. Merging `settings.json` never drops a project's `ask` or `deny` entry.
- Platforms or environments affected: Linux and macOS (Python 3.9 or newer, git).
- Effect on existing users: none until they run it and merge the PR.

## Risks
- **An edit is lost.** Only an exact match with a release is replaced; everything else is merged. Tests edit every kit file and check that each edit survives.
- **Branches in flight clash with the converted tracker** when they merge. The plan output names open task branches, so the owner can finish them first.
- **A release forgets to add to `history/`.** A test fails when the template and the newest version in `history/` differ.
- **A project with an unrecognised layout** (from before 1.0.0): the command stops and says so (less than 75% like every release; real projects score 93% or more).

## Verification plan
- Automated (`tests/update.sh`): scaffold a project from each release, 1.0.0 to 1.3.0, update it, and require the same kit files as a new project, with `check-context.sh` passing. Then: edits kept in every kit file; a conflict reported; a deleted file left alone; settings merged; tracker with old columns, extra columns, escaped pipes, unknown statuses and done rows; dirty checkout untouched; no remote; second run changes nothing.
- Existing: `tests/smoke.sh`, `tests/tasks.sh`, `check-context.sh`, shellcheck, CI.
- `plan` (read-only) on the owner's real projects before the PR is ready (the owner agreed).
- Manual checklist (owner): after merging and updating the plugin, update one small project, read its PR, then say "pick up" there. The others follow.

## Rollback
Close a project's PR, or revert it after merging. Reverting this repo's PR removes the command and leaves projects as they are.

## Out of scope
Updating the owner's real projects (after the merge, starting with one), changing priorities or urgency (T-006), the dashboard (T-007), Codex (T-008), an automatic "update available" message in each session, and updating without a PR.
