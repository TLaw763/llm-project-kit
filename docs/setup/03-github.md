# GitHub setup

## 1. Get the kit into your own repo

You were added as a collaborator on the kit repo. Make **your own** repo from it, so your project's history, issues and settings are yours.

**If the kit repo is marked as a template** (the repo owner: Settings → General → tick "Template repository"):
- On the kit's GitHub page: **Use this template → Create a new repository** → owner: you → name: your project (for example `archicad-wall-tools`) → **Private** → Create.

**If it isn't a template**, run these in Terminal (no placeholders except the repo name, which you choose):
```bash
gh repo clone KIT-OWNER/llm-project-kit my-archicad-addon
cd my-archicad-addon
git remote remove origin
gh repo create my-archicad-addon --private --source . --push
```
(`KIT-OWNER` is the GitHub account that shared the kit with you.)

Then clone your new repo where you keep projects (not inside OneDrive or Dropbox; sync tools and git fight):
```bash
cd ~/Documents
gh repo clone YOUR-ACCOUNT/my-archicad-addon
```

## 2. Repo settings (Settings → General)

- **Pull Requests:** allow **squash merging** only (untick merge commits and rebase merging); tick **Automatically delete head branches**.
- **Default branch:** `main`.
- **Features:** Issues on (optional per D-007); Wiki off (docs live in the repo).

## 3. Protecting `main`: free plan caveat

On GitHub Free, **branch protection rules and rulesets only work on public repos**. For a private repo on Free, "nothing lands on main without a PR and your OK" is enforced by:
- `AGENTS.md` and `context/working-rules.md` (R-001),
- `.claude/settings.json` (merges and pushes to main ask first; force-push is blocked).

That's enough with one owner and one assistant. If you later add human collaborators or want GitHub to enforce it, the options are GitHub Pro (paid) or a public repo. Record the choice as a decision.

## 4. Actions (CI)

- `.github/workflows/ci.yml` runs on pull requests to `main`. It starts with only the context check (cheap, Linux).
- Private repos get a monthly quota of free Actions minutes. **macOS runners use it at 10×**, so a Mac build on every PR uses the quota up fast, so the build job is commented out until you decide to turn it on (T-005). Check usage under Settings → Billing.

## 5. Adding collaborators later
Settings → Collaborators → Add people. Tell the assistant, so it records who can merge in `working-rules.md`.
