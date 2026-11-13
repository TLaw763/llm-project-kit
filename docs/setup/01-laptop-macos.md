# Mac setup

Installs everything the assistant needs to build, test, and run git and GitHub without you clicking through anything. Run the commands in **Terminal**. It takes about an hour, mostly downloads.

Written for the **Apple Silicon laptop** (the daily machine). For the **Intel iMac Pro**, the steps are the same; the differences are noted inline. Set it up only when D-003 or D-009 needs it (see `05-server-option.md`).

> Xcode's version must match what your Archicad version's API DevKit requires. Check the DevKit (or Graphisoft's CMake template) README **before** step 2, and note the answer. The assistant records it in `context/environment.md` during the first session.

## 1. Archicad
Install the target Archicad version and make sure it starts. Note the version and build (Archicad → About Archicad). On Apple Silicon, check it runs natively: Activity Monitor → the "Kind" column should say *Apple*, not *Intel* (Rosetta).

## 2. Xcode
- Install Xcode from the App Store, or the specific version the DevKit requires from developer.apple.com → Downloads. Several Xcode versions can sit side by side; rename the app, for example to `Xcode-16.2.app`.
- Open it once to accept the licence. Then:
```bash
xcode-select --install
sudo xcode-select -s /Applications/Xcode.app
xcodebuild -version
```
(If you installed a renamed Xcode, use its path in the `xcode-select -s` line.)

## 3. Homebrew and tools
```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```
Follow the "Next steps" the installer prints, to add `brew` to your shell. On Apple Silicon, brew lives in `/opt/homebrew`; on the Intel iMac Pro, in `/usr/local`. Then:
```bash
brew install git gh cmake python ripgrep
git --version
gh --version
cmake --version
python3 --version
rg --version
```

## 4. Git identity (keeps your private email out of the history)
On GitHub: **Settings → Emails** → tick "Keep my email addresses private" and copy the `…@users.noreply.github.com` address. Then run these, replacing the quoted text with your own name and that address:
```bash
git config --global user.name "Your Name"
git config --global user.email "12345678+yourname@users.noreply.github.com"
git config --global init.defaultBranch main
```

## 5. Sign in to GitHub from the command line
```bash
gh auth login
gh auth status
```
Choose: GitHub.com → HTTPS → "Login with a web browser".

## 6. Python environment for the Archicad JSON API (after cloning your repo, step 3 of the README)
Homebrew's Python doesn't allow installing packages globally, so the project uses its own environment in `.venv` (git-ignored). From the repo folder:
```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install archicad
```
Run `source .venv/bin/activate` in each new Terminal before running the integration tests. The assistant does the same (recorded in `context/environment.md`).

## 7. The assistant
See [02-llm-tool-and-permissions.md](02-llm-tool-and-permissions.md).

## 8. Optional
- **VS Code** (`brew install --cask visual-studio-code`), for reading Markdown and diffs, with the Claude Code extension if you prefer the assistant inside an editor.
- **GitHub Desktop** (`brew install --cask github`), if you like a visual git history. The assistant does the git work anyway.
