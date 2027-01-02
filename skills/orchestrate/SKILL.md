---
name: orchestrate
description: Decides whether work should be delegated at all, and if so to how many agents, on which model and reasoning effort, with what brief and review. Use before starting any subagent, delegate, reviewer or parallel session for development work, and when the user says "orchestrate", "delegate this", "use subagents", "run a builder and a reviewer", "which model should do this", "coordinate this across repos", or wants to use less of their subscription on agent work.
---

# Orchestrate

The policy is one file. Read it in full before you start any agent:

1. `docs/process/orchestration.md` in the current project, if it exists. The project may have edited it, so its copy wins.
2. Otherwise `../new-project/template/docs/process/orchestration.md`, relative to this skill's base directory. Outside a kit project, its references to `AGENTS.md`, task notes and working rules mean whatever that project uses instead. If the project has its own orchestration rules, they win; name any conflict to the owner.

Then:

1. **Choose the mode** (A direct, B one builder and one reviewer, C specialists) and say it in one line with the reason. Most work is A: do it yourself and stop here.
2. **For B or C, check which models and effort levels this machine offers**, pick from the routing table, and name both in every delegation. Never let an agent inherit your model by leaving it out.
3. **Write the brief** from the policy's compact template, and nothing beyond it. Agents report back compactly too; what the owner reads stays in plain English.
4. **Take the result through independent review**, with what blocks going back to the same builder.
5. **Log everything else** that you or the agents notice in `docs/findings.md`; don't fix it (policy §4). At the milestone, or when the session ends, go through the list with the owner (`docs/process/grill.md`, "Reviewing findings"). In a project without those files, keep the list in your final report.
6. **Stop and ask the owner** at any of the policy's stop points, unless the owner's "Delegation limits" rule (policy §6) says otherwise.

This skill doesn't give permission to delegate, merge, deploy or spend. The project's rules and the owner do.
