# KIT-AGT-02: Use fewer tokens when agents work together

> Where this task stands now, for a session that knows nothing about it. Rewrite it; don't append. Under 8 KB.

**Updated:** 2027-01-02 · **Branch:** none, merged · **PR:** #22 (`2e9ceff`), merged 2027-01-02

## Outcome
Sessions start smaller and stay shorter, and agents write to each other compactly (D-023, version 1.11.0). Everything a person reads stays in plain English.

## Next step
1. From 2027-01-16: measure real sessions that started on 1.11.0, with the same numbers as under Findings (context at the start, average context per turn, how often a session summarised itself). Compare, record the result here, then archive.
2. Update the plugin and the project folders on the iMac server, if the owner says so.
3. Ask the owner about two savings outside this repo: switch the Vercel plugin off in projects that don't use Vercel (about 3,400 tokens in every step), and shorten the workspace `CLAUDE.md` files above the projects (about 11k characters).

## Where it stands
- **Proof needed:** automated tests, plus real use for a week or two
- **Done and verified (2027-01-02):** the measurements below. The setting, set in project settings, makes a session summarise itself: with 100000, a Haiku 5.5 session did so four times at 67,000 to 71,000 tokens and finished its task; the same work without it reached 226,625 with no summary. Haiku 5.5 and Sonnet 5.6 each answered 10 of 10 questions from a compact brief, as from the plain one.
- **Done, not verified:** 200000 acting at about 170k is worked out from the test at 100000. The expected saving, 43 to 50% of main-session input, is a simulation over past sessions, not a measured result. One made-up brief was tested, not a real delegated task.
- **Rolled out (2027-01-02):** the plugin on the development computer, and all 12 other projects by PR. Open sessions keep the old rules until they restart.
- **Not done:** the plugin on the iMac server, the measurement (step 1), the two savings outside this repo (step 3).

## Findings
Source: Claude Code's local transcripts on one machine, 35 main sessions and 26 subagents. Delegates on other providers aren't included. Some of the work was on this kit, which inflates the kit-docs share.

| What | Measured |
|---|---|
| All tokens | 212.7M, mostly cached input; 2.0M output |
| Subagents' share | 5.8M |
| All subagent briefs | 22k characters, about 8k tokens |
| All subagents' final reports | 124k characters, about 40k tokens |
| Main session, average context per turn | 171k tokens |
| Main session, context at the start | median 51k tokens; sending it again each turn is about 30% of all main-session input |
| Subagent, context at the start | Opus median 39k, Sonnet 50k (one agent), Haiku 3.9k |
| Skill list at the start | median 31k characters |
| Instruction files at the start | median 15k characters in main sessions, 31k in subagents that load them; `AGENTS.md` is 19k |
| Tool output | 10.8M characters, about 29% from commands that touched kit docs |

The Haiku subagents start small because they load neither the instruction files nor the skill list.

Shorthand against plain English, same facts, real token counts (one sample each):

| Text | Opus 5.6 | Haiku 5.5 |
|---|---|---|
| Brief | 412 → 308 (-25%) | 413 → 305 (-26%) |
| Report | 389 → 248 (-36%) | 387 → 248 (-36%) |

Ceiling for shorthand in all briefs and reports, counting that the coordinator re-reads a report on every later turn: about 0.9M tokens, under 0.5% of the total.

## What was chosen, and what wasn't
- **Built:** `AGENTS.md` from 18,967 to 15,025 bytes, session steps in `docs/process/sessions.md`, earlier summaries, compact briefs and reports, the Vercel plugin off in this repo.
- **Session limit, simulated saving on main-session input:** 250k 28 to 31%, 200k 43 to 50%, 150k 49 to 55%. 200k gets most of it with fewer summaries.
- **Rejected:** a private code (a misread brief costs a correction round, and it saves little more), and a hard cap on command output (about break-even: the extra calls cost what it saves).

## Good to know
- Decisions: D-015 and D-018 (orchestration policy). Its §7 rules out counting tokens during work; this was a look back at existing records.
- Owner, 2027-01-02: agent-to-agent files can be in shorthand, "We would only need the results and other task documentation to be in english as that is something a human would read and would show up on the project over view".
- Task notes, the tracker, decisions, findings and status stay in English: the owner and the dashboard read them.
