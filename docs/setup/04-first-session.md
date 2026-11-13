# The first (bootstrap) session

This session turns the empty kit into **your** project. Set aside 2–3 hours. Do it in one sitting if you can, or over two sessions; the handoff carries the gap.

## Before you start
- Steps 1–4 in the README are done: tools installed, the assistant installed, your own repo cloned.
- Your scattered material (notes, old code, sketches, screenshots) is copied into `inbox/`.
- Archicad is installed. You don't need it open until step 4.

## Start it
Open the assistant in the repo folder and say:

> Read AGENTS.md and docs/setup/04-first-session.md, then run the bootstrap session with me.

(In Claude Code: `/bootstrap`.)

---

## The script (for the assistant)

Work through these steps in order. Keep the owner informed with short progress lines. Write results into the files as you go, not only at the end. Commit after each step with `docs: bootstrap step N: …` so nothing is lost if the session stops.

### Step 1: Machine check (T-002)
Run read-only version checks and fill in `context/environment.md`:
- `hostname`; OS version
- `git --version`, `gh --version`, `gh auth status` (account name only), `cmake --version`, `python3 --version`, `rg --version`; and, after `source .venv/bin/activate`, `python -m pip show archicad` (create the `.venv` per `01-laptop-macos.md` step 6 if it's missing)
- `sw_vers`, `uname -m` (arm64 = Apple Silicon), `xcodebuild -version`, `xcode-select -p`, `brew --version`
- Ask whether the Intel iMac Pro will be used (D-003 / D-009). If yes, note its macOS version and plan the same check there (`05-server-option.md`)
- Ask the owner for the Archicad version and build (Archicad → About Archicad) and the install path
- Report anything missing or mismatched, with the exact install command from `01-laptop-macos.md`. **Don't install anything yourself without asking.**

### Step 2: Interview
Ask these **a few at a time** (not all at once), and write the answers into `docs/product-scope.md` in the owner's words:
1. What does the add-on do, in one sentence? What problem does it solve, and for whom?
2. Walk me through how you'd use it: the clicks, from opening a project to the result.
3. What do you do today instead? How long does it take, and what goes wrong?
4. Who will use it: just you, your office, the public? Which Archicad versions and platforms do they have?
5. What must it **not** do (non-goals)? What's tempting but out of scope for now?
6. How will you know it's working and worth it?
7. Constraints: deadline, budget (free tiers only?), office IT rules, licensing, Teamwork/BIMcloud use?
8. What exists already: code, prototypes, GDL objects, scripts? (Check `inbox/`.)

Push for specifics. Vague answers ("make tagging easier") become concrete ones ("tag selected walls with their fire rating from property X in under 2 seconds for 500 walls").

### Step 3: Sort the inbox (T-004)
For each item in `inbox/`, propose where it goes (see `inbox/README.md`), in a short table. The owner confirms. Move the content, then list what's left to delete and delete it only on the owner's OK.

### Step 4: Starter decisions D-001 to D-010
Go through `docs/archicad/key-decisions.md` **one decision at a time** in the format from `docs/process/decisions.md`. Use the interview answers to sharpen each recommendation. Record each in the register as soon as it's decided, with the owner's words and today's date. Write ADRs for D-001, D-002 and D-005.

Confirm or adjust the default working rules R-001 to R-003. Ask: "Any other standing rules for how I work?" Record what they say.

### Step 5: Architecture, roadmap, tracker, status
- Draft `docs/architecture.md` from the decisions.
- Adjust `docs/roadmap.md` phases and gates to this project.
- Break Phase 0 and the start of Phase 1 into tracker items (T-006 onward), with priorities and who does each.
- Fill in `PROJECT_STATUS.md`.
- Fill in the version and platform matrix in `docs/archicad/README.md`.

### Step 6: Set up the build skeleton (start of T-003, if time allows)
- Bring in Graphisoft's CMake add-on template per D-005: get it, check its licence and README, and place it under `src/` per the architecture. Do this on branch `build/T-003-addon-skeleton`.
- Locate or download the API DevKit for the target version (ask before downloading; record the path in `environment.md`).
- Build it. Record the exact build commands in `context/environment.md` and `README.md`.
- Ask the owner to load it in Archicad (Add-On Manager) and confirm it appears. Record the exact steps that worked.
- Open a PR; the owner merges when happy.

### Step 7: First handoff
Run the end-of-session protocol (AGENTS.md §2): the handoff with a concrete "First thing next session", tracker, status, `scripts/check-context.sh`, commit, push. Tell the owner:

> "Next time, open the assistant here and say 'pick up where we left off'."

---

## After bootstrap: check it worked
Close the session. Open a fresh one and say only **"pick up where we left off"**. The reply should name the phase, the last thing done, what's in flight, what needs you and a recommended next step, without you explaining anything. If something's missing, say what, and the assistant fixes the files that should have held it.
