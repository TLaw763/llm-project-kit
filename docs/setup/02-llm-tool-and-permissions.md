# The assistant: tool, permissions, and what it needs

## Which tool

**Recommended: Claude Code, used from the Claude desktop app for macOS**, which gives you a GUI. Claude Code runs on your laptop, inside the project folder, so it can read the repo, edit files, run builds and tests, and use git and `gh`. That's what this kit is built around.

Ways to run it, all with the same project setup:

| Way | GUI? | Notes |
|---|---|---|
| Claude desktop app → **Code** | Yes | Pick the project folder; best fit if you prefer a GUI |
| VS Code + Claude Code extension | Yes | The assistant beside your files and diffs |
| Terminal: `claude` | No | Same thing in a terminal |

It needs a Claude subscription that includes Claude Code (Pro or Max) or an API account. Install it from claude.ai/download (desktop app), or follow the current instructions in Anthropic's Claude Code docs for the CLI and the VS Code extension. Install commands change; use the ones in the docs.

**Other assistants** (Codex, Cursor, Copilot agent, Gemini CLI…) read `AGENTS.md`, so the protocols, tone and context files work the same way. You lose the session-start hook, the slash commands and the `.claude/settings.json` permissions, and need to set up the equivalents in that tool.

## Permissions: what's set up already

`.claude/settings.json` (committed, applies to everyone using the repo):

- **Mode `acceptEdits`:** the assistant edits files without asking each time. You review the result through git diffs and PRs, which is where review belongs.
- **Allowed without asking:** reading and searching; git read and branch operations; commits and pushes to branches; `gh` PR, issue and run viewing plus PR creation; `cmake`, `ctest` and the project's scripts; running Python tests; fetching docs from Graphisoft and GitHub.
- **Always asks:** `gh pr merge`, `gh release`, `git tag`, `git push` to `main` (handoff commits ask the first time; allow them for the session if you're happy), installing packages (`pip`, `brew`), deleting files with `rm`.
- **Blocked:** force-push, `git reset --hard`, `rm -rf`, deleting repos, reading `.env` files or key and certificate files.

Personal tweaks go in `.claude/settings.local.json`, which git ignores. In a session, `/permissions` shows and edits the rules.

**If prompts get annoying:** say "add an allow rule for that". The assistant proposes a *narrow* rule (for example `Bash(python tests/integration/*)`, not `Bash(python *)`) through a PR. Avoid "bypass permissions" or "skip all prompts" modes on a machine that also holds real work and client projects.

## What the assistant needs on the machine to be effective

| Need | Why | Set up in |
|---|---|---|
| Git (Homebrew) | Version control | 01 |
| `gh`, signed in | PRs, CI status, releases from the command line | 01, 04 |
| CMake + the Xcode version the DevKit requires | Building without clicking through Xcode (D-005) | 01 |
| Archicad API DevKit for each target version | Headers to check API calls against; build dependency | first session |
| Python + `archicad` package | Integration tests through the JSON API | 01 |
| Archicad installed (owner runs it) | Layer 3 and 4 tests | 01 |
| `ripgrep` (`rg`) | Fast search through the DevKit headers | 01 |
| Web access to Graphisoft and GitHub docs | Checking API facts instead of guessing | allowed in settings |

**What it should *not* have:** your Graphisoft account password, licence keys, signing certificates, or access to folders with real client projects beyond reading (R-002). If a build or signing step needs a secret, you run that step, or you put the secret where only that tool reads it (for example the macOS keychain or a CI secret), never in the repo or the chat.

## Session-start hook

`.claude/hooks/session-start.sh` runs when a session starts or resumes. It prints the top of `PROJECT_STATUS.md`, the handoff's "First thing next session", the git state and open PRs into the assistant's context, so even a lazy "hi" starts with the right context. It uses the `bash` that ships with macOS.

## Model and effort

Use the strongest model available on your plan for planning, decisions and debugging. A faster model is fine for routine edits. In Claude Code, `/model` switches.
