# Gotchas

Traps hit once, written down so they aren't hit twice: build quirks, API surprises, tool behaviour, things that look right but aren't. The assistant adds an entry whenever something cost more than about 15 minutes, or would have caused a wrong "it works" claim.

Format: **symptom** → cause → fix or how to avoid. Add the date and versions where relevant.

---

- **An awk loop over `match()` never ends** (2026-12-25, `scripts/archive.sh`) → a function called inside the loop runs `match()` too and overwrites the global `RSTART` and `RLENGTH`, so the loop stops moving forward → copy both into variables right after the `match()` you loop on. The same trap inside one assignment (`X[substr(s, RSTART, …)] = f(…)`) passes with mawk and busybox but fails with gawk and the macOS awk, which evaluate the right side first. Test another awk with `TEST_AWK=/path/to/awk bash tests/tasks.sh`.
- **`gh pr edit` fails with "Projects (classic) is being deprecated"** (2027-01-01, gh 2.45.0, development computer) → this version of `gh` still asks for a field GitHub removed, and the edit is not saved → update the text with `gh api -X PATCH repos/OWNER/REPO/pulls/12 -F body=@file`.
- **A session summarises itself well before the number in `CLAUDE_CODE_AUTO_COMPACT_WINDOW`** (2027-01-02, Claude Code, Haiku 5.5) → the setting is the window's size, and Claude Code keeps about 30,000 tokens of it free: 100000 acted at 67,000 to 71,000 → set it about 30,000 above the size you want. The lowest value is 100000.

<!-- Example:
- **Tests pass locally but fail in CI with a timezone mismatch** (2026-11-20, Node 24) → the local machine runs SAST, CI runs UTC → set `TZ=UTC` in the test script so both agree.
-->
