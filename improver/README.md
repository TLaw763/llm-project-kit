# Lessons improver

An opt-in, self-improving loop for Claude Code, after the "harnessing-level recursion" idea in Google's [Harness²](https://github.com/google-research/harness2). This is only the improver side: nothing here runs benchmarks or executor agents. The finished sessions themselves are the evidence.

```
session ends (≥ 3 prompts)
   └─ SessionEnd hook → background reflect-worker.sh (the session isn't kept waiting)
        ├─ condense.py: transcript → prompts, replies, tool calls, errors and rejections
        └─ claude -p --model sonnet, no tools, prompt.md
             ├─ global lessons  → ~/.claude/project-kit/lessons/LESSONS.md   (one git commit per update)
             └─ project lessons → <project>/context/lessons.md            (kit projects; the wrap-up commits it)
next session starts
   ├─ SessionStart hook (plugin)  → global lessons into context
   └─ SessionStart hook (project) → that project's lessons into context
```

A lesson is kept only with evidence: the user corrected the assistant, rejected a tool call or stated a preference, or one approach failed and another worked. Each one carries a "seen N×" count and a date, duplicates are merged, and the weakest are dropped past 40 global or 25 project lessons. No secrets or personal data are recorded.

## Turn it on or off

```bash
bash improver/improver.sh enable    # creates ~/.claude/project-kit/lessons and starts a git history there
bash improver/improver.sh status    # on/off, lesson count, last runs
bash improver/improver.sh disable   # stops it; the lessons are kept
```

The `new-project` skill offers to turn it on once per machine. When it's off, the hooks do nothing.

**Cost:** one background `claude -p` call (Sonnet) per session that ends with at least 3 prompts, on your own Claude sign-in. If the sign-in expires, the calls fail quietly (see `reflect.log`) until you sign in again. For unattended use, `claude setup-token` makes a long-lived token.

## Review and undo

```bash
cd ~/.claude/project-kit/lessons
git log -p LESSONS.md      # every change, one commit per session
git revert <sha>           # undo a bad update
cat reflect.log            # what each run did
```

Project lessons are ordinary files in each repo and show up in `git diff` before the wrap-up commits them.

## Settings (environment variables)

| Variable | Default | What it does |
|---|---|---|
| `PROJECT_KIT_LESSONS_DIR` | `~/.claude/project-kit/lessons` | where the global lessons live |
| `PROJECT_KIT_MIN_PROMPTS` | `3` | shorter sessions are skipped |
| `PROJECT_KIT_REFLECT_MODEL` | `sonnet` | model for the reflection call |

Needs `jq`, `python3`, `git` and the `claude` CLI on the PATH. Works on Linux and macOS.
