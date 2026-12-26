# Project status

> One screen. The assistant updates it whenever the state changes. Details live in the linked files.

**Last updated:** 2026-12-26

| | |
|---|---|
| **Project** | LLM project kit: a Claude Code plugin that gives long-running AI-assisted projects a memory in the repo (handoff, decisions, tracker, lessons) and a dashboard across them |
| **Status** | 1.4.0 released 2026-12-25 (update command for projects already on the kit) |
| **Phase** | Rollout and dogfooding ([roadmap](docs/roadmap.md)) |
| **Stack** | Bash, Python 3 (standard library only), one static HTML page; Claude Code plugin manifests |
| **Runs on / hosting** | Users' machines through the plugin marketplace; nothing hosted |
| **Repo** | [TLaw763/llm-project-kit](https://github.com/TLaw763/llm-project-kit) (public) |

## In flight
- T-010: 1 of 8 projects updated to 1.4.0 ([note](docs/tasks/T-010.md))

## Next up (top 3; full list in [tracker](docs/tracker.md))
1. T-010: update the owner's projects to 1.4.0 ([note](docs/tasks/T-010.md))
2. T-006: reassess priorities (T-007, tasks across all projects on the dashboard, waits on it)
3. T-001: server-hosted hub

## Waiting on the owner
- T-010: say "pick up" in a new session in the first updated project, then give the go for the rest

## Known risks
- Not tested on macOS: the owner has no Mac (T-003).
- The improver calls `claude -p` in the background: a Claude Code CLI change can break it silently (it logs to `reflect.log`).
