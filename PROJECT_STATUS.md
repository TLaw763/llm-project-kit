# Project status

> One screen. The assistant updates it whenever the state changes. Details live in the linked files.

**Last updated:** 2027-01-01

| | |
|---|---|
| **Project** | LLM project kit: a Claude Code plugin that gives long-running AI-assisted projects a memory in the repo (handoff, decisions, tracker, lessons) and a dashboard across them |
| **Status** | 1.6.0 released 2027-01-01 (orchestration policy and `orchestrate` skill, D-015) |
| **Phase** | Rollout and dogfooding ([roadmap](docs/roadmap.md)) |
| **Stack** | Bash, Python 3 (standard library only), one static HTML page; Claude Code plugin manifests |
| **Runs on / hosting** | Users' machines through the plugin marketplace; nothing hosted |
| **Repo** | [TLaw763/llm-project-kit](https://github.com/TLaw763/llm-project-kit) (public) |

## In flight
The 1.6.0 rollout: 9 of 12 projects are on it (2027-01-01). One PR is green and waits for the owner's merge; two wait until their paused builds resume.

## Next up (top 3; full list in [tracker](docs/tracker.md))
1. T-006: reassess priorities (T-007, tasks across all projects on the dashboard, waits on it)
2. T-001: server-hosted hub
3. T-008: make the new-project skill available to Codex

## Waiting on the owner
Merge the last green kit update PR. The other two need their full checks first, which are paused.

## Known risks
- Not tested on macOS: the owner has no Mac (T-003).
- The improver calls `claude -p` in the background: a Claude Code CLI change can break it silently (it logs to `reflect.log`).
