# Project status

> One screen. The assistant updates it whenever the state changes. Details live in the linked files.

**Last updated:** 2026-12-13

| | |
|---|---|
| **Project** | LLM project kit: a Claude Code plugin that gives long-running AI-assisted projects a memory in the repo (handoff, decisions, tracker, lessons) and a dashboard across them |
| **Status** | 1.2.0 released 2026-12-13 (dashboard) |
| **Phase** | Rollout and dogfooding ([roadmap](docs/roadmap.md)) |
| **Stack** | Bash, Python 3 (standard library only), one static HTML page; Claude Code plugin manifests |
| **Runs on / hosting** | Users' machines through the plugin marketplace; nothing hosted |
| **Repo** | [TLaw763/llm-project-kit](https://github.com/TLaw763/llm-project-kit) (public) |

## In flight
- _none_

## Next up (top 3; full list in [tracker](docs/tracker.md))
1. T-001: use the dashboard's build script for a server-hosted hub (a separate private repo)
2. T-002: let `registry.sh` mark rows as "not on the kit" so the dashboard can tell tracked repos from kit projects without reading them
3. T-003: test the plugin on macOS (bash 3.2 paths are covered by CI only in part)

## Waiting on the owner
- _nothing_

## Known risks
- The improver calls `claude -p` in the background: a Claude Code CLI change can break it silently (it logs to `reflect.log`).
