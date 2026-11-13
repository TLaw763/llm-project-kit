---
description: Take the current work through build, test, self-review and PR. Never merges
---
Take the current slice to a ready-for-review PR, following `docs/process/git-workflow.md`:

1. Make sure you're on a `<type>/T-NNN-…` branch, not `main`.
2. Build every configuration and target version available on this machine; run unit tests; run `bash scripts/check-context.sh`. Fix failures. Don't continue while anything is red.
3. If Archicad-dependent behaviour changed, ask the owner whether Archicad is open on the right fixture, then run the integration tests.
4. Review `git diff main...HEAD` as a reviewer would (Claude Code: `/code-review`) and fix findings.
5. Commit (imperative summary, why in the body, T-/D- refs), push, and open the PR with **every** section of `.github/pull_request_template.md` filled in, including real test output, what isn't covered, and the manual checklist.
6. Set the tracker item to `review` or `owner-test`.
7. Tell the owner: PR number, 3-line summary, what's verified, exactly what to test in Archicad. **Don't merge.** Merge only when the owner says "merge" for this PR.

$ARGUMENTS
