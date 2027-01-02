# Project status

> One screen. The assistant updates it whenever the state changes. Details live in the linked files.

**Last updated:** 2027-01-02

| | |
|---|---|
| **Project** | LLM project kit: a Claude Code plugin that gives long-running AI-assisted projects a memory in the repo (handoff, decisions, tracker, lessons) and a dashboard across them |
| **Status** | 1.11.0 released 2027-01-02 (sessions start smaller and summarise earlier, agents brief each other compactly; D-023). It follows 1.10.0 (agents log what they find outside their task, D-022) |
| **Phase** | Rollout and dogfooding ([roadmap](docs/roadmap.md)) |
| **Stack** | Bash, Python 3 (standard library only), one static HTML page; Claude Code plugin manifests |
| **Runs on / hosting** | Users' machines through the plugin marketplace; nothing hosted |
| **Repo** | [TLaw763/llm-project-kit](https://github.com/TLaw763/llm-project-kit) (public) |

## In flight
Nothing. 1.11.0 is on the development computer and in all 12 other projects (2027-01-02); the iMac server's plugin is still on 1.10.0. Its real saving is measured from 2027-01-16 (KIT-AGT-02). Their tasks keep `T-012` numbers until their ranking sessions (KIT-TSK-04). A trial of the new task IDs for `cards-core` is on a local, unpushed branch there (`test/project-kit-1.8.0`).

## Next up (top 3; full list in [tracker](docs/tracker.md))
1. T-001: server-hosted hub
2. T-006: reassess priorities
3. KIT-DSH-06: the map's Decisions and Axo views

## Waiting on the owner
- Update the plugin and the project folders on the iMac server to 1.11.0?
- Two savings outside this repo: the Vercel plugin off in projects that don't use Vercel, and shorter shared `CLAUDE.md` files above the projects ([note](docs/tasks/KIT-AGT-02.md)).
- Vercel says "Account is blocked" on pull requests in `cards-core` and `dean`.
- The ranking sessions, one per project: a small one first, then this repo.

## Known risks
- Not tested on macOS: the owner has no Mac. A contributor will run the test (accepted 2027-01-02, [T-003](docs/tasks/T-003.md)).
- The improver calls `claude -p` in the background: a Claude Code CLI change can break it silently (it logs to `reflect.log`).
