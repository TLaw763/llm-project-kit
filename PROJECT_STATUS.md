# Project status

> One screen. The assistant updates it whenever the state changes. Details live in the linked files.

**Last updated:** 2027-01-01

| | |
|---|---|
| **Project** | LLM project kit: a Claude Code plugin that gives long-running AI-assisted projects a memory in the repo (handoff, decisions, tracker, lessons) and a dashboard across them |
| **Status** | 1.8.0 released 2027-01-01 (task IDs by area, a required grill that agrees the ranking; D-019, D-020) |
| **Phase** | Rollout and dogfooding ([roadmap](docs/roadmap.md)) |
| **Stack** | Bash, Python 3 (standard library only), one static HTML page; Claude Code plugin manifests |
| **Runs on / hosting** | Users' machines through the plugin marketplace; nothing hosted |
| **Repo** | [TLaw763/llm-project-kit](https://github.com/TLaw763/llm-project-kit) (public) |

## In flight
KIT-DSH-04: the project map (D-021), on `feat/KIT-DSH-04-project-map`. 1.8.0 is not installed or rolled out yet; all projects are on 1.7.0, `cards-core` on 1.5.0. A trial of 1.8.0 on `cards-core` is on a local, unpushed branch there (`test/project-kit-1.8.0`).

## Next up (top 3; full list in [tracker](docs/tracker.md))
1. T-006: reassess priorities (KIT-DSH-04, the overview upgrade, waits on it)
2. T-001: server-hosted hub
3. T-008: make the new-project skill available to Codex

## Waiting on the owner
- The ranking session for this repo, and for one small project first.

## Known risks
- Not tested on macOS: the owner has no Mac (T-003).
- The improver calls `claude -p` in the background: a Claude Code CLI change can break it silently (it logs to `reflect.log`).
