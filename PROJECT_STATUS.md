# Project status

> One screen. The assistant updates it whenever the state changes. Details live in the linked files.

**Last updated:** 2027-01-02

| | |
|---|---|
| **Project** | LLM project kit: a Claude Code plugin that gives long-running AI-assisted projects a memory in the repo (handoff, decisions, tracker, lessons) and a dashboard across them |
| **Status** | 1.9.0 released 2027-01-02 (the project map, D-021). It follows 1.8.0 (task IDs by area, a required grill that agrees the ranking; D-019, D-020) |
| **Phase** | Rollout and dogfooding ([roadmap](docs/roadmap.md)) |
| **Stack** | Bash, Python 3 (standard library only), one static HTML page; Claude Code plugin manifests |
| **Runs on / hosting** | Users' machines through the plugin marketplace; nothing hosted |
| **Repo** | [TLaw763/llm-project-kit](https://github.com/TLaw763/llm-project-kit) (public) |

## In flight
The 1.9.0 rollout: the plugin is on both machines, and all 12 other projects have an open update PR (2027-01-02). None is merged yet. A trial of the new task IDs for `cards-core` is on a local, unpushed branch there (`test/project-kit-1.8.0`).

## Next up (top 3; full list in [tracker](docs/tracker.md))
1. T-001: server-hosted hub
2. T-006: reassess priorities
3. KIT-DSH-06: the map's Decisions and Axo views

## Waiting on the owner
- Merging the 12 update PRs for 1.9.0.
- The ranking sessions, one per project: a small one first, then this repo.

## Known risks
- Not tested on macOS: the owner has no Mac (T-003).
- The improver calls `claude -p` in the background: a Claude Code CLI change can break it silently (it logs to `reflect.log`).
