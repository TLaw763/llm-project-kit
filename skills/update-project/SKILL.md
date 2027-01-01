---
name: update-project
description: Brings a project that is already on the project kit up to the installed kit version, on a branch with a PR, keeping the project's own edits. Use when the user says "update this project to the latest kit", "update the project files", "update all my projects", "which kit version is this project on", or when a project's kit version is older than the installed plugin. For a project that isn't on the kit yet, use new-project instead.
---

# Update a project to the installed kit version

A project has its own copy of the kit's files. This skill updates them without losing the project's edits. The script does the mechanical part in a separate worktree; you resolve what needs judgement and open a PR. **Don't merge it yourself** unless the owner agreed the rollout as a plan.

The script is `update.py` in this skill's base directory. It needs git and Python 3.9 or newer. `python3 "<base directory>/update.py" --help` lists its options.

It updates to the version of the **installed plugin**. If the owner expects a newer one, they update the plugin first: `claude plugin marketplace update llm-project-kit`, then `claude plugin update project-kit@llm-project-kit`, then a new session.

## 1. Look first

```bash
python3 "<base directory>/update.py" plan "<project folder>"
```

For every registered project, `plan --all` gives a few lines each. `plan` writes nothing. It reads the project's main branch as last fetched, not the working folder. Exit code 3 means something needs an answer or will conflict; 1 means it stopped on a project, with the reason.

Tell the owner in a few lines what would change, and:
- **NEEDS AN ANSWER** (a tracker status the kit doesn't know): ask what each one means, with your suggestion (`planned` → `todo`). Don't guess. Ask once per project.
- **Unmerged task branches:** they may conflict with the new tracker. Suggest merging the active ones first; the owner decides.
- **"don't look like any release":** the project comes from something older than 1.0.0. Stop and say so. Use `--from` only if the owner knows the version.

If the owner only asked what would change, stop here.

## 2. Prepare the update

```bash
python3 "<base directory>/update.py" apply "<project folder>" --status "planned=todo"
```

One `--status` for each answer. It fetches, makes the branch `chore/project-kit-<version>` from the remote's main branch, and prints the worktree's path and what is left to do. The project's own folder isn't touched. Do the rest **in that worktree**.

## 3. Finish it by hand

1. **Conflicts** (`<<<<<<< this project`): keep what the project's edit was for, and add what the kit changed. If the two contradict each other, ask the owner. For "the project has its own file here", compare it with the kit's and propose a merge. Note each one for the PR.
2. **The handoff**, if it was archived: rewrite `context/SESSION-HANDOFF.md` from the kit's version (`<base directory>/../new-project/template/context/SESSION-HANDOFF.md`) as a short project summary, under 8 KB, with a link to the archived file. Where an open task stands goes in its own `docs/tasks/<ID>.md` (template: `docs/templates/task-note.md`), only for tasks the old handoff says something about. Don't invent state: move what is written.
3. **`check:` lines** about the tracker: a `blocked` task that waits on another task or decision becomes `todo` with that number under **Needs**. Leave priorities and urgency as they are.
4. **Permission entries the kit dropped:** in a `.claude/settings.json` the project has edited, the script keeps every `ask` and `deny` entry, also ones the kit no longer has. Compare them with the kit's file, list the leftovers for the owner, and remove an entry only if they agree (or already agreed to that release's change).
5. **Other tools' instructions** in the project that describe the old session protocol (for example a rule in `context/working-rules.md`): tell the owner; don't edit working rules yourself.

## 4. Ranking session and new task IDs

Only if the script's list asks for it: the project still numbers its tasks `T-012`. It's **required**, and it needs the owner, so don't do it in a rollout that runs without them: leave the PR open at this step instead. Say first how many open tasks there are. About 10 minutes for a small project.

1. Propose, in one message: the **project code** (the script's, or a clearer one; `plan` and `apply` take `--code`), three to eight **areas**, and one table of the open tasks **in the order you suggest**, with for each the old number, new ID, a short title, priority, what it needs, and the reason for its place. Follow the worktree's `docs/process/naming.md` and `docs/process/grill.md`. Done tasks get an ID too, in their area; no discussion needed.
2. The owner corrects it and says yes. Nothing is renamed before that.
3. In the worktree's `docs/tracker.md`, fill in the project code and the Areas table. Write a map outside the worktree, one line per task: old number, tab, new ID, and optionally a tab and a new title. Then preview and write:

```bash
python3 "<base directory>/update.py" rename "<worktree>" --map "<map file>"
python3 "<base directory>/update.py" rename "<worktree>" --map "<map file>" --write
```

   The old number stays in the tracker (`APP-PAY-05 (was T-012)`), so old branches and PRs still lead to the task. Decisions, archived notes and lessons keep the old numbers on purpose.
4. Look for the project's own scripts, data files and how-to text that expect `T-` numbers: `git grep -nE 'T-[0-9\[\\]' -- ':!*.md'`, and the text above `## Active`. The rename only changes the kit's Markdown files. Adapt them in the same PR, and compare their output before and after.
5. Set the agreed priorities and needs, put the open rows in the agreed order (the script never moves rows), and put the date in **Ranking agreed**. Check that `bash scripts/next-task.sh` names the task the owner expects.

If the owner wants to do this later, `T-012` keeps working: say so in the PR and log it as a task.

## 5. Check and open the PR

1. `bash scripts/check-context.sh` passes, `bash scripts/next-task.sh` names a sensible task, and `git diff --check` finds no conflict markers.
2. Read the whole `git diff HEAD` once, including new files. Anything of the project's that disappeared is a bug: put it back and tell the owner.
3. Commit as `chore: update the project kit to <version>`, `git push -u origin HEAD`, and open a PR with the project's template. List: the versions, files merged with the project's edits, conflicts and how you resolved them, status changes the owner chose, tasks moved to Done, and the rewritten handoff to read.
4. Remove the worktree with the command the script printed. The branch stays.
5. Wait for CI. If the owner agreed the rollout as a plan, merge when it's green. Otherwise give the owner the PR, what to check and the merge command. Without a remote, there is no PR: give the owner the command that merges the branch.

After the merge, other machines only need `git pull`. Don't run the update again there.

## Several projects

One project at a time, one PR each. If this is the first update with this version, do one small project first and let the owner check it before the rest. Skip projects with nothing to update. At the end, give one list: PRs to review, questions left, and projects that stopped, with the reason.
