# LLM project kit

![A session told "pick up where we left off" reads the project's status, handoff, rules, tracker and decisions, checks git and open PRs, then reports where things stand, what needs the owner and the next step.](media/cover.png)

A Claude Code plugin that gives every project the same system for long-running work with an AI assistant, across many sessions and many projects, in any tech stack.

The goal is that every session can start with one short sentence:

> "Pick up where we left off."
> "What's next?"
> "What still needs my attention?"

The assistant then knows the decisions already made, the work in flight, the rules you've set and what to do next. You don't re-explain anything. All of it lives in the project repo as plain Markdown, so nothing depends on one tool's private memory, one machine or one chat history. Any assistant that reads `AGENTS.md` (Codex, Cursor, Copilot, Gemini CLI and others) can use a project set up this way. The plugin is just the quickest way to install it and to keep track of many projects at once.

## Install

In Claude Code:

```
/plugin marketplace add TLaw763/llm-project-kit
/plugin install project-kit@llm-project-kit
```

### Getting new versions

Claude Code doesn't update plugins from third-party marketplaces by itself unless you turn that on. Do it once per machine: run `/plugin`, open the **Marketplaces** tab, select `llm-project-kit` and turn on auto-update.

To update by hand instead, in a terminal:

```
claude plugin marketplace update llm-project-kit
claude plugin update project-kit@llm-project-kit
```

Then restart Claude Code, or run `/reload-plugins` in an open session. Projects already on the kit are updated separately: see [Updating projects to a newer kit](#updating-projects-to-a-newer-kit).

## What it gives you

| Skill | Say | It does |
|---|---|---|
| `new-project` | "Start a new project called …" / "Set up the project kit in this repo", or just start planning a new app, platform or rebuild | Copies the project system into a new or existing folder (never overwrites a file), sets up git and, if you say yes, a private GitHub repo, registers the project, then runs the bootstrap session: machine check, interview, inbox sort, starter decisions, roadmap and first tracker items. On an existing repo it reads the code, docs and history first and asks you only to confirm. |
| `update-project` | "Update this project to the latest kit" / "Update all my projects" | Brings a project that is already on the kit up to the installed version, on a branch with a PR. Your own edits to the kit's files stay. |
| `projects` | "What's going on across my projects?" / "What's ready or outstanding?" | Reads every registered project's status, handoff, git state and open PRs, then answers in four groups: what needs you, what the assistant can do next, what's stale, and which project to work on. |
| `orchestrate` | "Delegate this" / "Use a builder and a reviewer", or whenever the assistant is about to start another agent | Decides whether the work needs delegating at all, then picks the smallest suitable model and effort, writes a compact brief and keeps the review independent. Agents write to each other in few words; everything you read stays in plain English. The policy is `docs/process/orchestration.md` in each project, so other assistants follow it too. You can change three of its limits (a provider that runs out, high effort, a second round of corrections) and give a standing yes to parallel agents with one rule in `context/working-rules.md`. These are instructions, not a technical lock. |

### It starts by itself when a project starts

You don't have to remember to call it. The plugin's session-start hook adds one short instruction to every session that isn't already in a kit project: when a new project comes up (a new app, site, tool or platform, or combining or rebuilding existing projects), the assistant first checks the idea in a few lines: what it's really for, whether something already does it, the simplest way to get it, what it costs to keep running, and whether it would do it. "Don't build this" is a normal answer. If you go ahead, it asks once, *"Want me to set it up with the project kit now?"*. On yes, `new-project` leads the inception and carries over what was already discussed. On no, it doesn't ask again that session. Inside a project, a big new idea gets the same short check.

### Lessons improver (opt-in)

An optional loop that learns how you like to work, after the improver idea in Google's Harness². After each session it reviews the transcript in the background with one `claude -p` call, keeps only lessons backed by evidence (a correction, a rejected step, an approach that failed and one that worked), and feeds them into later sessions: global lessons for every session, and each project's own `context/lessons.md`. It's off until you turn it on; `new-project` offers it once per machine. Details, cost and undo: [improver/README.md](improver/README.md).

### The registry: every session knows your projects

`new-project` adds each project to `~/.claude/project-kit/projects.md`, one table row per project (name, folder, repo, one line). With your OK it adds `@~/.claude/project-kit/projects.md` to `~/.claude/CLAUDE.md`, so every Claude session, in any folder, knows which projects exist and where their state lives. The registry is per machine, since paths differ; register a project again after cloning it somewhere else.

### Updating projects to a newer kit

A project keeps its own copy of the kit's files, so updating the plugin doesn't change it. After [a plugin update](#getting-new-versions), open a session and say "update this project to the latest kit". It:

- compares each kit file with every released version. Files you never edited are replaced; edited ones get the kit's changes merged in, and your edits stay. If both changed the same lines, the assistant resolves it and lists it in the PR;
- adds the tracker's newer columns, keeps every row, and asks you about statuses the kit doesn't know;
- archives the old handoff word for word and writes the short summary that replaced it;
- holds a short ranking session with you and gives the tasks their new IDs, if the project still uses `T-012`;
- records the version in `.project-kit`.

Everything happens in a separate worktree, on a branch made from `main`, so your folder and unfinished work aren't touched. You review and merge the PR. A project on GitHub is updated once; other machines pull it. To only look: `python3 skills/update-project/update.py plan --all` writes nothing.

### Dashboard: every project on one page

`bash dashboard/dashboard.sh serve` builds a static page from the registry and serves it on `http://127.0.0.1:8765`. It opens on a map of every task, with what needs you beside it:

| View | Shows |
|---|---|
| **Constellation** | every task of every project as a dot, joined to what it waits for; a bigger dot holds up more work |
| **Tracks** | a line for each area: finished left of today, open tasks after everything they need |
| **Spine** | the Git history: `main` as a thick line, and the branches that left it and came back, or are still open |
| **Ripple** | one task, what it waits for and everything that waits for it |

Click a dot for the task, its branches, decisions and a prompt to copy. `Ctrl+K` searches, `1` to `4` switch views. The lines between tasks come from the tracker's **Needs** column.

**Projects** has a card for each project with its phase, next step, open and done items and what's waiting on you. Opening a card shows that project's status, tracker, roadmap, decisions and Markdown docs.

- **Branches:** a squashed branch is gone from Git, so the build asks GitHub where it started and what was on it, through `gh` and your own sign-in. Without `gh`, or with `PROJECT_KIT_DASHBOARD_GITHUB=no`, it uses Git alone: you still see where each squash landed.
- **Your own colours and fonts:** put a CSS file at `~/.claude/project-kit/dashboard-theme.css` that sets the variables at the top of `dashboard/site/map.css`, with a `prefers-color-scheme: dark` block for dark mode.

It's read-only: it never writes to a project. `dashboard.sh build` only rebuilds (into `~/.claude/project-kit/dashboard`); `build.py --registry FILE --out DIR` builds from any registry file, for example on a server that clones the repos.

## What a project gets

```
AGENTS.md                  the assistant's operating manual (any tool reads it)
CLAUDE.md                  Claude Code entry point → imports AGENTS.md
PROJECT_STATUS.md          one-screen status, always current
.project-kit               the kit version this project is on
context/
  SESSION-HANDOFF.md       short project summary for every session
  working-rules.md         standing rules from you, in your words, with dates
  environment.md           machine facts and commands (never secrets)
  gotchas.md               traps already hit once
  lessons.md               how to work on this project, learned with evidence (improver or wrap-up)
docs/
  decision-register.md     D-001… every decision: options, choice, your words, consequences
  tracker.md               APP-PAY-05… every work item, in the order you agreed, with priority, urgency and what it needs
  findings.md              bugs and gaps agents noticed but didn't fix, until you've reviewed them
  tasks/                   one note per open task: where it stands, next step
  archive/                 finished tasks' notes and plans, old handoffs
  product-scope.md         what it is, and what it is not
  architecture.md · roadmap.md · phases/ · adrs/
  handover/                docs for whoever takes it over, plus the clean-room check
  session-notes/           incident notes and investigations
  process/                 session steps, bootstrap, grill, naming, decisions, git workflow, testing, orchestration, communication style
  templates/               task note, slice plan, manual check, phase gate, session note, handover check
inbox/                     dump scattered notes here for the bootstrap session to sort
scripts/
  next-task.sh             works out the one next task from the tracker
  archive.sh               archives a finished task and fixes the links; refuses one without the proof it needs
  check-context.sh         checks the context files are consistent (CI runs it)
.claude/                   permissions, the briefing and task-reminder hooks, slash commands
.github/                   PR template and CI
```

Each project is self-contained: the slash commands and the session-start hook live in the project, so a teammate or another machine without the plugin gets the same behaviour.

## Daily use, inside a project

| You say | The assistant does |
|---|---|
| "Pick up where we left off" / `/pickup` | Checks git and PRs, takes the one task that ranks first, reads its note and tells you where it stands and why it won, in about 10 lines. `/pickup APP-PAY-05` takes that task instead |
| "What's next?" / `/whats-next` | The top 3 tracker items that can start now, why, and what's blocked. "Do APP-PAY-05 next" pins a task to the top |
| "Grill me on this" / `/grill` | Questions you before a new project or a large plan (required for both), a few at a time and each with a recommendation, then agrees what comes first. `/grill ranking` only reviews the order |
| "What needs my attention?" / `/attention` | Only what's waiting on you: decisions, reviews, manual checks, merges, deadlines |
| "Let's decide X" / `/decide` | Options with what each results in and its cost to reverse, a recommendation, then records your choice in your words |
| "Get it ready" / `/ready` | Branch, build, test, self-review and a PR with evidence. Inside a plan you agreed, it also merges and goes on; otherwise it waits for your "merge" |
| "Wrap up" / `/wrap-up` | Updates the task's note, tracker, decisions and status (or archives a finished task), then commits and pushes |

### One outcome per session

Each session works on one task until it's done, including tests, fixes, review and merge. When something else comes up, the assistant logs it in the tracker and asks whether to open a new session for it. "Stay here" overrides that. In Claude Code, a small hook repeats the current task with each prompt, taken from the branch name (`feat/APP-IMP-02-csv-import`).

`bash scripts/next-task.sh` picks the next task. It drops everything that can't start (blocked, claimed by another branch, waiting on you, not due to start, on another machine) and scores the rest by priority, urgency, due date and how much each one unblocks. The same tracker always gives the same single answer, and it says why.

### Task IDs say where, the ranking says when

`APP-PAY-05` is task 5 in the payments area of the project `APP`, and `APP-PAY-05.3` is a step of it. You can read it out of context, for example in a branch name or on the dashboard. An ID never changes, so it says nothing about the order.

You agree the order in a grill session: the areas, the priorities, what each task needs, and which comes first within a priority. The assistant suggests changes later; only you make them, by priority, deadline, dependency, place in the list or a pin. An urgent task can jump the agreed order, and the briefing then says so and why.

Projects that still use `T-012` keep working. Updating one includes a short ranking session in which its tasks get their new IDs; the old number stays in the tracker, so old branches and PRs still lead to the task.

## What the assistant will and won't do on its own

It **will**, without asking: read the repo, edit files, create branches, build, run tests, commit to a branch, push branches, open PRs, and commit handoff and docs updates.

**Once you've agreed a plan** and its decisions are recorded, it also merges when CI is green and starts the plan's next task. Missing keys, access and manual checks go on a list. You review everything once, at the end, and then decide on the release.

It **will ask first** before it merges work outside an agreed plan, tags or releases, deploys, deletes anything it or the plan didn't create, changes an accepted decision or a working rule, installs software, touches real data or production, or does anything outside the repo.

It **won't**: force-push `main`, read or print secrets, or claim something works unless it ran it or you confirmed it.

Change any of these by telling the assistant; it records the change in `context/working-rules.md`.

## Lessons built in

These come from running a multi-repo project this way for months:

1. **One source of truth per kind of fact.** Decisions go in the register and work items in the tracker. Neither is repeated across five files.
2. **Record decisions in the owner's words, with the date.** A quote settles arguments later; a summary alone doesn't.
3. **Keep the notes short.** A session reads one project summary and one task's note, 8 KB each at most. Finished ones are archived. A handoff that grows to 60 KB stops being read properly, and `check-context.sh` fails the build before that happens.
4. **Use absolute dates and exact references.** `2026-11-13`, `PR #12`, commit `a1b2c3d`. Never "yesterday" or "the last PR".
5. **Commands must be copy-pasteable,** one short line each. No `<placeholders>`. Say which machine and which shell.
6. **Say what's verified and what isn't.** "Built and unit-tested; not yet checked on a phone" is a complete, honest status. A task's note can say how much proof it needs, and the task stays open until it has it or you waive it.
7. **Reality beats the handoff.** Every session checks git and the PRs before trusting the notes.
8. **Handover docs are tested, not assumed.** A fresh session with only the docs has to get the project running.
9. **Decide while planning, review at the end.** An agreed plan is the go for all of its merges. Releases wait for one wrap-up. Without an agreed plan, nothing merges until you say so.
10. **Learn from corrections, with evidence.** A lesson is recorded only when something actually went wrong or you corrected the assistant, and it's dropped when it stops being true.

## Without Claude Code

Copy `skills/new-project/template/` into your project (rename `gitignore` to `.gitignore`, and replace `{{PROJECT_NAME}}`, `{{PROJECT_CODE}}` and `{{DATE}}`), or run `bash skills/new-project/scaffold.sh <folder> <name> <code>`. Then tell your assistant: "Read AGENTS.md and docs/process/bootstrap.md, then run the bootstrap session with me."

## Repo layout

```
.claude-plugin/            plugin and marketplace manifests
hooks/                     plugin hooks: offer new-project when planning starts; run the improver
improver/                  the opt-in lessons improver (reflect worker, prompt, on/off script)
dashboard/                 build.py + site/: the read-only project map and dashboard; dashboard.sh serves it
skills/new-project/        SKILL.md, scaffold.sh, registry.sh, project-code.sh, template/, history/ (released template files)
skills/update-project/     SKILL.md, update.py: updates projects that are already on the kit
skills/projects/           SKILL.md
tests/smoke.sh             scaffolds a project and checks it (CI runs it, with map.test.cjs for the map)
media/                     README cover and the script that records it
```

## Licence

MIT. See [LICENSE](LICENSE). The Archicad add-on edition this started from is tagged [`archicad-edition`](https://github.com/TLaw763/llm-project-kit/tree/archicad-edition).
