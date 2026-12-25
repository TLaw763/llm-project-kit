# Project status

> One screen. The assistant updates it whenever the state changes. Details live in the linked files.

**Last updated:** 2026-12-25

| | |
|---|---|
| **Project** | LLM project kit: a Claude Code plugin that gives long-running AI-assisted projects a memory in the repo (handoff, decisions, tracker, lessons) and a dashboard across them |
| **Status** | 1.2.1 released 2026-12-13 (dashboard links) |
| **Phase** | Rollout and dogfooding ([roadmap](docs/roadmap.md)) |
| **Stack** | Bash, Python 3 (standard library only), one static HTML page; Claude Code plugin manifests |
| **Runs on / hosting** | Users' machines through the plugin marketplace; nothing hosted |
| **Repo** | [TLaw763/llm-project-kit](https://github.com/TLaw763/llm-project-kit) (public) |

## In flight
- _none_

## Next up (top 3; full list in [tracker](docs/tracker.md))
1. T-004: one-outcome sessions, task notes, ranking and archiving ([plan](docs/phases/T-004-one-outcome-sessions-plan.md))
2. T-005: update command for projects already on the kit (after T-004)
3. T-006: reassess priorities, then T-007: tasks across all projects on the dashboard

## Waiting on the owner
- _nothing_

## Known risks
- The improver calls `claude -p` in the background: a Claude Code CLI change can break it silently (it logs to `reflect.log`).
