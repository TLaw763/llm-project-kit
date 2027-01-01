# Project status

> One screen. The assistant updates it whenever the state changes. Details live in the linked files.

**Last updated:** 2027-01-01

| | |
|---|---|
| **Project** | LLM project kit: a Claude Code plugin that gives long-running AI-assisted projects a memory in the repo (handoff, decisions, tracker, lessons) and a dashboard across them |
| **Status** | 1.7.0 released 2027-01-01 (idea check, proof before done, delegation limits an owner can change; D-016, D-017, D-018) |
| **Phase** | Rollout and dogfooding ([roadmap](docs/roadmap.md)) |
| **Stack** | Bash, Python 3 (standard library only), one static HTML page; Claude Code plugin manifests |
| **Runs on / hosting** | Users' machines through the plugin marketplace; nothing hosted |
| **Repo** | [TLaw763/llm-project-kit](https://github.com/TLaw763/llm-project-kit) (public) |

## In flight
The 1.6.0 rollout: 10 of 12 projects are on it (2027-01-01). The last two have open PRs that wait until their paused builds resume. 1.7.0 is not installed or rolled out to projects yet.

## Next up (top 3; full list in [tracker](docs/tracker.md))
1. T-006: reassess priorities (T-007, tasks across all projects on the dashboard, waits on it)
2. T-001: server-hosted hub
3. T-008: make the new-project skill available to Codex

## Waiting on the owner
The last two kit update PRs: they need their full checks first, once the owner resumes those builds.

## Known risks
- Not tested on macOS: the owner has no Mac (T-003).
- The improver calls `claude -p` in the background: a Claude Code CLI change can break it silently (it logs to `reflect.log`).
