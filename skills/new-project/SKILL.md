---
name: new-project
description: Project inception. Sets up the project system (AGENTS.md, status, session handoff, decision register, tracker, lessons, handover docs) in a new or existing project, registers it, and leads the bootstrap (interview, decisions, plan, first handoff). Use as soon as planning starts for a new project, including when the user wants to build, start or create a new app, site, tool, service or platform, to combine or rebuild existing projects into a new one ("take X and Y and make a new platform"), or says "set up the project kit", "bootstrap this project", or wants an existing repo managed across sessions. Checks a new idea in a few lines before any setup, then offers itself with one yes/no question unless the user asked for it by name. Any tech stack.
---

# New project (or adopt an existing one)

You are installing a project system whose goal is that every future session can start with "pick up where we left off" and know the decisions, the work in flight, the owner's rules and the next step, without the owner re-explaining. All state lives in the project repo as Markdown, so it works with any assistant, any machine and any stack.

This skill's base directory holds:
- `template/`: the files copied into the project (`AGENTS.md` is the operating manual; read it after scaffolding, because the project will run on it from now on).
- `scaffold.sh <dir> <name> [code]`: copies the template, never overwrites, lists what it skipped.
- `project-code.sh suggest <name> [dir]`: suggests a project code no other registered project uses.
- `registry.sh`: the cross-project registry (`add`, `list`, `status`, `path`).

Keep the owner informed with one-line progress notes. Commit after each step so an interrupted session can resume from git.

## 0. Check the idea, offer, then lead

**Check a new idea first**, at its first mention and before any setup, plan or interview. Skip this if it was already done in the conversation, or if the project already exists and only needs the kit. Look before you answer (the owner's registered projects, existing tools), then say in a few lines:

1. What is this really for?
2. Does something already do it?
3. What is the simplest way to get it?
4. What will it cost to keep running (money, upkeep, attention)?
5. Would you do it? "Don't build this" is a normal answer; say so when it's true.

Ask two questions at most, and only if the answer could change your advice. Say what you didn't check. This isn't the interview: that comes in step 5, and doesn't ask these things again. Then the owner decides. If they drop the idea, stop here and set nothing up.

If this skill started because a conversation turned into planning a new project (the owner didn't ask for the kit by name), offer it once in one yes/no question, for example:

> "This is turning into a new project. Want me to set it up with the project kit now, so the plan, decisions and tracker live in the repo from the start? It takes a few minutes, and we carry on planning inside it."

- **No:** carry on without it and don't offer again this session.
- **Yes**, or the owner asked by name: take the lead through the steps below. Then:
  - **Carry over what was already discussed**, the idea check included. Ideas, constraints and choices from earlier in the conversation go into `docs/product-scope.md`, the decision register (owner's words and today's date) and `inbox/` notes. Don't ask again what the owner already said.
  - **Reference projects.** If the new project draws on existing repos (combining, rebuilding or replacing them), list them in `docs/product-scope.md` under "What exists already" with their paths, and ask once whether they are a **feature reference only** (write new code; don't copy it) or a **code source**. Record the answer as a decision. Read them; don't change them.

## 1. Work out the mode, folder and name

- **New:** the folder doesn't exist or is empty (a fresh `git init` counts as empty).
- **Adopt:** the folder already has code or docs. Same steps, but you read before you ask, and nothing that exists is overwritten.

Default folder: the current working directory if the owner is in the project, otherwise ask where it should live (suggest the folder their other projects sit in). Default name: the folder name. Ask only what you can't infer.

If the folder already has `AGENTS.md` **and** `context/SESSION-HANDOFF.md`, it's already on the kit: skip to step 4 (register) and tell the owner. If `registry.sh status` shows an older kit version, offer the `update-project` skill; don't scaffold over it.

## 2. Scaffold

```bash
bash "<this skill's base directory>/scaffold.sh" "<project folder>" "<project name>" "<project code>"
```

The project code starts every task ID (`APP` in `APP-PAY-05`). Get a suggestion from `project-code.sh`, or make a clearer one, and tell the owner; they confirm it in the bootstrap. Left out, the script picks one. If the script says it's taken, choose another.

Then handle what it skipped:
- **CLAUDE.md existed:** add `@AGENTS.md` as its first line (tell the owner; their existing content stays below it).
- **.gitignore existed:** make sure it ignores `.env`, `.env.*` (except `.env.example`) and `.claude/settings.local.json`. Add the missing lines only.
- **README.md existed:** leave it. Add a one-line pointer to `PROJECT_STATUS.md` only if the owner agrees.
- **Anything else that existed** (`docs/architecture.md`, `.github/pull_request_template.md`, `.claude/settings.json`…): compare, and propose a merge to the owner instead of overwriting. For `.claude/settings.json`, merge the `permissions` lists and the `SessionStart` and `UserPromptSubmit` hooks.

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

Ask whether to run it now (about an hour; it can stop and resume from git) or later. If later, the first task in the tracker (`<code>-FND-01`) is the bootstrap, so a later "pick up where we left off" starts there.

Run it by following the project's own `docs/process/bootstrap.md` (scaffolded in step 2), so the project doesn't depend on this plugin. For **adopt**, its "existing codebase" note applies at every step: read the code, docs, history and backlog first, draft from them, and ask only to confirm or correct.

**The grill is part of it and isn't optional** (`docs/process/grill.md`): the interview, and then the owner's yes on areas, priorities and order. The bootstrap isn't finished while the tracker says **Ranking agreed:** _not yet_.

## 6. Lessons improver (optional, once per machine)

The project has `context/lessons.md`, which the assistant reads at the start of each session. The plugin's improver can keep it, and a global lessons library, up to date by itself: after each session with at least 3 prompts, a background `claude -p` call (Sonnet, on the owner's own sign-in) reviews the session and records evidence-backed lessons. Global lessons are fed into every session; project lessons go into that project's `context/lessons.md` and are committed at wrap-up.

Check `bash "<this skill's base directory>/../../improver/improver.sh" status`. If it's off, ask once:

> "Turn on the lessons improver? After each session, it uses one background Claude call to learn from corrections and failures, then feeds the lessons into later sessions. You can turn it off any time."

On yes, run it with `enable`. On no, leave it; the assistant still adds lessons to `context/lessons.md` by hand at wrap-up.

## 7. Check it worked

The last section of `docs/process/bootstrap.md` covers this: a fresh session told only "pick up where we left off" should report the phase, last thing done, what's in flight, what needs the owner and exactly one next task.

## Rules while doing this

- Never overwrite an existing file without the owner's OK. `scaffold.sh` already refuses to.
- Never read or print secrets (`.env*`, keys). If the project needs one, record *where* it lives in `context/environment.md`, never its value.
- Anything outside the project folder needs a yes first: creating a GitHub repo, editing `~/.claude/CLAUDE.md`, turning on the improver, or installing software. The one exception is the registry row, which is this skill's job.
- Reference projects are read-only. Never edit, move or archive them as part of the inception.
- Use absolute dates (`2026-12-02`), and give the owner copy-pasteable commands, one short line each.
