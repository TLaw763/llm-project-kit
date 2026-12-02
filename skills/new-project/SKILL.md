---
name: new-project
description: Set up the project system (AGENTS.md, status, session handoff, decision register, tracker, handover docs) in a new or existing project, register it so every session knows it exists, and run the bootstrap interview. Use when the user starts a new project, says "set up the project kit", "add the project system to this repo", "bootstrap this project", or wants an existing repo managed across sessions the same way. Works for any tech stack.
---

# New project (or adopt an existing one)

You are installing a project system whose goal is that every future session can start with "pick up where we left off" and know the decisions, the work in flight, the owner's rules and the next step, without the owner re-explaining. All state lives in the project repo as Markdown, so it works with any assistant, any machine and any stack.

This skill's base directory holds:
- `template/`: the files copied into the project (`AGENTS.md` is the operating manual; read it after scaffolding, because the project will run on it from now on).
- `scaffold.sh <dir> <name>`: copies the template, never overwrites, lists what it skipped.
- `registry.sh`: the cross-project registry (`add`, `list`, `status`, `path`).

Keep the owner informed with one-line progress notes. Commit after each step so an interrupted session can resume from git.

## 1. Work out the mode, folder and name

- **New:** the folder doesn't exist or is empty (a fresh `git init` counts as empty).
- **Adopt:** the folder already has code or docs. Same steps, but you read before you ask, and nothing that exists is overwritten.

Default folder: the current working directory if the owner is in the project, otherwise ask where it should live (suggest the folder their other projects sit in). Default name: the folder name. Ask only what you can't infer.

If the folder already has `AGENTS.md` **and** `context/SESSION-HANDOFF.md`, it's already on the kit: skip to step 4 (register) and tell the owner.

## 2. Scaffold

```bash
bash "<this skill's base directory>/scaffold.sh" "<project folder>" "<project name>"
```

Then handle what it skipped:
- **CLAUDE.md existed:** add `@AGENTS.md` as its first line (tell the owner; their existing content stays below it).
- **.gitignore existed:** make sure it ignores `.env`, `.env.*` (except `.env.example`) and `.claude/settings.local.json`. Add the missing lines only.
- **README.md existed:** leave it. Add a one-line pointer to `PROJECT_STATUS.md` only if the owner agrees.
- **Anything else that existed** (`docs/architecture.md`, `.github/pull_request_template.md`, `.claude/settings.json`…): compare, and propose a merge to the owner instead of overwriting. For `.claude/settings.json`, merge the `permissions` lists and the `SessionStart` hook.

Read `.claude/settings.json` and adjust the allow list to the project's stack (for example `Bash(npm test:*)`, `Bash(pnpm:*)`, `Bash(pytest:*)`, `Bash(cargo test:*)`). Keep the `ask` and `deny` lists.

## 3. Git and GitHub

- No git repo yet: `git init -b main`, then commit everything as `chore: add project kit`.
- **Adopt** an existing repo with a remote: put the kit on a branch `docs/project-kit`, push it and open a PR. `AGENTS.md` and `.claude/settings.json` change how the assistant behaves, so the owner reviews them. Don't merge until they say so.
- No GitHub repo: offer `gh repo create <name> --private --source . --push`. **Ask first**: it creates something outside this machine. Private unless the owner says public.

## 4. Register the project

```bash
bash "<this skill's base directory>/registry.sh" add "<name>" "<project folder>" "<repo URL or ->" "<one line: what it is>"
```

Then check whether `~/.claude/CLAUDE.md` imports the registry (look for a line containing `project-kit/projects.md`). If it doesn't, ask the owner once:

> "Add `@~/.claude/project-kit/projects.md` to your `~/.claude/CLAUDE.md`? Every Claude session would then know which projects exist and where they live (one table row each)."

On yes, append that line under a short heading. On no, leave it; the `projects` skill still reads the registry.

The registry is per machine (paths differ). On another machine, register the project again after cloning it.

## 5. Bootstrap session

Ask whether to run it now (about an hour; it can stop and resume from git) or later. If later, the handoff's "First thing next session" already points to it, so a later "pick up where we left off" starts there.

Run it by following the project's own `docs/process/bootstrap.md` (scaffolded in step 2), so the project doesn't depend on this plugin. For **adopt**, its "existing codebase" note applies at every step: read the code, docs, history and backlog first, draft from them, and ask only to confirm or correct.

## 6. Check it worked

The last section of `docs/process/bootstrap.md` covers this: a fresh session told only "pick up where we left off" should report the phase, last thing done, what's in flight, what needs the owner and the next step.

## Rules while doing this

- Never overwrite an existing file without the owner's OK. `scaffold.sh` already refuses to.
- Never read or print secrets (`.env*`, keys). If the project needs one, record *where* it lives in `context/environment.md`, never its value.
- Anything outside the project folder needs a yes first: creating a GitHub repo, editing `~/.claude/CLAUDE.md`, or installing software. The one exception is the registry row, which is this skill's job.
- Use absolute dates (`2026-12-02`), and give the owner copy-pasteable commands, one short line each.
