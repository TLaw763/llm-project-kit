# Git and GitHub workflow

How every change gets from an idea to `main`. The assistant runs all of this except the final "merge" decision and anything in Archicad's GUI, which belong to the owner.

## Branches

- `main` is always buildable and holds only reviewed work.
- One branch per slice: `<type>/T-NNN-short-name`, for example `feat/T-012-wall-tagging` or `fix/T-019-undo-crash`.
- Types: `feat`, `fix`, `refactor`, `docs`, `test`, `build`, `chore`, `spike`.
- Spike branches are throwaway. Their *findings* go into docs, the register or gotchas through a docs commit; their code is rewritten properly in a real slice.

## Before every commit

1. Build. Use every configuration you can build on this Mac (Debug and Release; each target AC version per D-002; each architecture per D-003).
2. Run unit tests: `ctest --test-dir build --output-on-failure` (adjust to the build layout in `context/environment.md`).
3. Run `bash scripts/check-context.sh`.
4. Read `git diff --staged`. Check for stray debug code, secrets, build outputs, changes outside the slice, and docs that no longer match.

## Commits

```
Add wall tag command for selected walls

Reads the selection through adapter::Selection, computes tags in
core::Tagging and writes them in one undoable command. Fixture
walls-basic.pln covers straight and curved walls.

T-012, D-006
```

- Summary: imperative mood, 72 characters or fewer, describes the change, not the process.
- Body: *why*, and anything a reviewer wouldn't see from the diff.
- Reference the tracker and decision IDs.
- Commit identity: the owner's GitHub name and their GitHub **noreply** email (Settings → Emails), so their private email stays out of the history.

## Pull requests

1. `git push -u origin HEAD`
2. Open the PR with the template: `gh pr create --base main --title "<summary>" --body-file <filled template>`. Alternatively run `gh pr create --base main --fill` and then edit the body to match `.github/pull_request_template.md`. **Fill in every section.**
3. Self-review: read the PR diff top to bottom as a reviewer would (Claude Code: `/code-review`). Fix what you find before asking the owner.
4. Wait for CI. If it fails, fix it. Don't ask the owner to review a red PR.
5. Tell the owner: PR number, 3-line summary, what's verified, and **exactly what they need to test in Archicad** (link to the checklist in the PR).
6. Set the tracker item to `review` or `owner-test`.

## Merging

- **Only when the owner says "merge" for that specific PR** (R-001). "Looks good" isn't "merge"; if it's ambiguous, ask "merge #N?".
- `gh pr merge N --squash --delete-branch`, then `git switch main && git pull --ff-only`.
- Record the merged SHA in the tracker (move the item to Done) and in the handoff.
- If `main` moved since the PR was opened: `git fetch && git rebase origin/main`, rebuild and retest, then `git push --force-with-lease` **on your own branch only**.

## What may skip a PR

Only context and docs bookkeeping: `context/`, `docs/`, `PROJECT_STATUS.md`. Commit these straight to `main` with the prefix `handoff:` or `docs:`. Anything that changes code, build files, CI, `.claude/settings.json` or `AGENTS.md` behaviour goes through a PR. The owner can see and veto behaviour changes that way.

## Never

- Force-push `main`, or rewrite pushed history on `main`.
- Commit build outputs (`build/`, `.bundle`, `DerivedData/`), IDE state (`xcuserdata/`), secrets, or real Archicad projects.
- Merge your own PR without the owner's go.
- Delete a branch you didn't create, or one with unmerged work, without asking.

## Releases (Phase 3, or earlier if the owner wants builds to share)

1. All PRs for the release are merged; the manual checklist has passed in every target AC version and on each architecture in D-003 (x86_64 on the iMac Pro).
2. Update `CHANGELOG.md` (create it at the first release) and bump the version where the add-on declares it.
3. With the owner's go: `git tag -a v1.2.0 -m "v1.2.0"`, then `git push origin v1.2.0`.
4. Build from the tag. Zip each build per AC version (`MyAddOn-1.2.0-AC28-mac-universal.zip`, or `-arm64` per D-003; use `ditto -c -k --keepParent` so the bundle survives zipping) and attach them: `gh release create v1.2.0 <zips> --notes-file <notes>`.
5. Record the release in the handoff and the tracker.

## GitHub plan notes (free tier)

- **Branch protection and rulesets aren't available for private repos on GitHub Free.** So "PR only, owner merges" is enforced by these rules and the assistant's permissions, not by GitHub. Making the repo public or upgrading to Pro would allow enforced protection. That's the owner's call (R-003).
- **Actions minutes:** private repos get a monthly free quota. macOS runners use it at 10×. CI runs on PRs only (not every push) to save minutes. See `.github/workflows/ci.yml`.
