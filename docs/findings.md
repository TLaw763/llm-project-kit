# Findings

Bugs, gaps and issues that were noticed during a plan or by delegates, and deliberately not fixed on the spot ([why, and what does get fixed](process/orchestration.md)). Nothing here is a task yet: the owner reviews the list first ([how](process/grill.md)), and a separate session does the fixing.

- **ID:** `F-001`, counting on across both tables. Never reused.
- **Finding:** what goes wrong or is missing, and where (file and line).
- **Effect:** who notices, and when.
- **Found in:** the task or PR, the role (builder, reviewer, coordinator) and the date.
- **Sure?** `confirmed` (seen happening, or plain from the code) or `suspected`.
- Keep it to a few lines each. No secrets, and no details of a security hole if the repo is public: say only that there is one, and tell the owner.

## To review

| ID | Finding | Effect | Found in | Sure? | Suggestion |
|---|---|---|---|---|---|
| F-001 | A kit update that adds a new file doesn't check whether the project's formatter covers it (`skills/update-project`). In `cards-core`, 1.10.0 added `docs/findings.md`, which failed `format` | The next person to run that project's full check: `main` is red for a reason outside their work. Fixed there with the 1.11.0 update | KIT-AGT-02 rollout, coordinator, 2027-01-02 | confirmed | The skill runs the project's format check before its PR, and adds the kit's files to the ignore list when they're listed there already |
| F-002 | `update-project` doesn't say to follow the project's own checks before merging. The 1.10.0 rollout skipped the full local checks and separate review that some projects require | Same as F-001: a break is found one release later | KIT-AGT-02 rollout, coordinator, 2027-01-02 | confirmed | One line in the skill: read the project's own merge rules, and quote the result in the PR |

## Reviewed

| ID | Finding | Outcome (date) |
|---|---|---|
