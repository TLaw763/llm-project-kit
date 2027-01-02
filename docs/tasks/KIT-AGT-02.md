# KIT-AGT-02: Use fewer tokens when agents work together

> Where this task stands now, for a session that knows nothing about it. Rewrite it; don't append. Under 8 KB.

**Updated:** 2027-01-02 · **Branch:** `spike/KIT-AGT-02-token-savings` (not pushed) · **PR:** _none yet_

## Outcome
We know where the tokens go in orchestrated work, and the owner has chosen which savings to build. Everything a person reads stays in plain English.

## Next step
1. The owner picks a direction (see "Options"). Record it in `docs/decision-register.md`, then plan the change.
2. Wait for KIT-AGT-01 (PR #21) to merge before editing `docs/process/orchestration.md` or `AGENTS.md`: it changes both.

## Where it stands
- **Proof needed:** none (research; the change that follows gets its own level)
- **Done and verified:** the measurements below, 2027-01-02.
- **Done, not verified:** the ceiling for shorthand is an estimate. Shorthand was tried on one made-up brief and one made-up report.
- **Not done:** whether agents do equally good work from compact briefs; how much each startup saving gives; any change to the policy.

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

## Options
- **A. Compact briefs and reports:** fixed fields, no filler, normal words. Small saving, cheap to add, and the owner can still check what an agent was told.
- **B. Smaller startup and shorter sessions:** a shorter `AGENTS.md`, fewer unneeded skills and plugins, delegates that load only what they need, less tool output. The larger saving, and more work.
- **Recommended:** B first, with A added to the same change.
- **Not recommended:** a private code. It saves little more, and a misread brief costs a correction round.

## Good to know
- Decisions: D-015 and D-018 (orchestration policy). Its §7 rules out counting tokens during work; this was a look back at existing records.
- Owner, 2027-01-02: agent-to-agent files can be in shorthand, "We would only need the results and other task documentation to be in english as that is something a human would read and would show up on the project over view".
- Task notes, the tracker, decisions, findings and status stay in English: the owner and the dashboard read them.
