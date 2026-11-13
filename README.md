# LLM project kit (Archicad add-on edition)

This is a starter repo for running a software project with an AI coding assistant (an LLM) as a long-term collaborator. The goal is that every session starts with one short sentence:

> "Pick up where we left off."
> "What's next?"
> "What still needs my attention?"

The assistant then knows the decisions already made, the work in flight, the rules you've set and what to do next. You don't have to re-explain anything. All of it lives in this repo as plain Markdown, so nothing depends on one tool's private memory, one machine or one chat history.

It's set up for an **Archicad add-on**, and is tuned for Claude Code. Any assistant that reads `AGENTS.md` can use it (Codex, Cursor, Copilot, Gemini CLI and others).

---

## How it works

```
You: "pick up where we left off"
        │
        ▼
LLM reads, in order:
  AGENTS.md                    how to behave (tone, rules, protocols)
  PROJECT_STATUS.md            one-screen state of the project
  context/SESSION-HANDOFF.md   where the last session stopped, what's next
  context/working-rules.md     standing rules you've set
  docs/decision-register.md    every decision, why, and what it locks in
  docs/tracker.md              every work item and its status
        │
        ▼
LLM checks git + open PRs, then replies in about 10 lines:
  where we are · what's in flight · what needs you · recommended next step
        │
        ▼
… work: branch → build → test → PR → your review → merge …
        │
        ▼
You: "wrap up" (or /handoff)
LLM updates the handoff, tracker, decisions and status, then commits and pushes
```

The rule that makes this work: **if it isn't written in the repo, it didn't happen.** Decisions, rules, gotchas and progress are written into the right file during the session, not left in the chat.

## Getting started

| Step | What | Guide |
|---|---|---|
| 1 | Install the tools on your Mac | [01-laptop-macos.md](docs/setup/01-laptop-macos.md) |
| 2 | Set up the assistant and its permissions | [02-llm-tool-and-permissions.md](docs/setup/02-llm-tool-and-permissions.md) |
| 3 | Create **your own** repo from this kit on GitHub | [03-github.md](docs/setup/03-github.md) |
| 4 | Put your existing notes, sketches and code in `inbox/` | [inbox/README.md](inbox/README.md) |
| 5 | Run the first (bootstrap) session with the assistant | [04-first-session.md](docs/setup/04-first-session.md) |
| Later | Optional: run the assistant on a second machine or a server | [05-server-option.md](docs/setup/05-server-option.md) |

Step 5 is where you and the assistant draft the project together: scope, target Archicad versions, platforms, architecture, roadmap and the first decisions. The kit gives the structure; that session fills it in.

## Daily use

| You say | The assistant does |
|---|---|
| "Pick up where we left off" / `/pickup` | Reads the context files, checks git and PRs, and tells you where things stand and what it recommends next |
| "What's next?" / `/whats-next` | The top items from the tracker, with any blockers and the decisions they depend on |
| "What needs my attention?" / `/attention` | Only the items waiting on you: decisions, reviews, manual tests in Archicad, merges |
| "Let's decide X" / `/decide` | Lays out the options, what each one results in and its cost to reverse, then gives its recommendation. It records your choice |
| "Ship it" / `/ship` | Branch, build, test, self-review and open a PR with evidence. **It doesn't merge until you say so** |
| "Wrap up" / `/handoff` | Updates the handoff, tracker, decisions and status, then commits and pushes |

## Folder map

```
AGENTS.md                  the assistant's operating manual (canonical; every tool reads it)
CLAUDE.md                  Claude Code entry point → imports AGENTS.md
PROJECT_STATUS.md          one-screen status (always current)
context/
  SESSION-HANDOFF.md       latest session + "first thing next session"
  working-rules.md         standing rules from you (with date + your words)
  environment.md           machine facts: paths, versions, accounts (no secrets)
  gotchas.md               traps already hit once, so they aren't hit twice
docs/
  decision-register.md     D-001… every decision: options, choice, consequences
  tracker.md               T-001… every work item
  product-scope.md         what the add-on is and is not
  architecture.md          how it's built
  roadmap.md               phases and their exit gates
  adrs/                    long-form records for big, hard-to-reverse decisions
  phases/                  per-phase plans and gate evidence
  session-notes/           archived older handoffs, incident notes
  process/                 git workflow, testing, decisions, communication style
  archicad/                Archicad API notes and the starter decision list
  setup/                   install and setup guides (this README's table)
  templates/               PR, slice plan, session note, manual test, phase gate
inbox/                     dump scattered material here for the bootstrap session to sort
scripts/check-context.sh   checks the context files are consistent (CI runs it)
.claude/                   Claude Code settings, permissions, hooks, slash commands
.github/                   PR template and CI
```

## What the assistant will and won't do on its own

It **will**, without asking: read anything in the repo, edit files, create branches, build, run tests, commit to a branch, push branches, open PRs, and commit handoff and docs updates.

It **will ask first** before it merges a PR, tags or publishes a release, deletes anything outside its own branch, changes an accepted decision, changes `working-rules.md`, installs software, or does anything outside this repo.

It **won't**: force-push `main`, read or print secrets, or claim something works in Archicad unless it has run it or you've confirmed it.

You can change any of these. Tell the assistant, and it records the change in `context/working-rules.md`.

## Using a different assistant

`AGENTS.md` is written for any assistant. Claude Code reads it through `CLAUDE.md`. The slash commands in `.claude/commands/` are Claude-only, but each one is a short Markdown prompt, so with another tool you can paste or adapt it. The session-start hook is also Claude-only; other tools follow the reading order in `AGENTS.md`.

## Lessons this kit builds in

These come from running a multi-repo project this way for several months:

1. **One source of truth per kind of fact.** Decisions go in the register and work items in the tracker. Neither is repeated across five files.
2. **Record decisions in the owner's words, with the date.** "Owner, 2026-11-13: 'Apple Silicon only for now; universal once the office needs it, tested on the iMac Pro'" settles arguments later. A summary alone doesn't.
3. **Keep the handoff short.** It holds the latest session and the "first thing next session" list. Older sessions go to `docs/session-notes/`. A handoff that grows to 60 KB stops being read properly.
4. **Use absolute dates and exact references.** Write `2026-11-13`, `PR #12`, commit `a1b2c3d`. Never "yesterday" or "the last PR".
5. **Commands must be copy-pasteable.** No `<placeholders>`. Say which machine and which shell to run them in.
6. **Say what's verified and what isn't.** "Built and unit-tested; not yet loaded in Archicad" is a complete, honest status.
7. **Nothing merges without you saying so.** The assistant prepares everything up to the merge button.
