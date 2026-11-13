# Optional: a second Mac, or a server

**Default (D-009): everything on the Apple Silicon laptop.** This page covers what changes if you add a second machine, and what each option results in for an Archicad project.

## The constraint that decides most of this

**Archicad and the add-on toolchain (Xcode) need macOS.** There's no Linux Archicad and no headless Archicad. So:
- A Linux server **can't** build the add-on with the official toolchain, and **can't** test it in Archicad.
- It **can** host the assistant for planning, docs, decisions, code review, tracker work, and editing code that's then built and tested on a Mac.

## You already have a second Mac: the Intel iMac Pro

The owner has access to a 27" **Intel** iMac Pro. That gives two separate uses, which can be combined:

1. **Intel test machine (D-003).** If the add-on ships as a universal build (arm64 + x86_64), the x86_64 half can only really be tested by running Archicad on an Intel Mac. The iMac Pro covers that. It's needed only when an Intel pass is due (per D-003, for example at releases), not every day.
2. **Always-on project machine (option B below).** It can run the assistant, Archicad and the toolchain, and you connect to it from the laptop with Screen Sharing.

**Check first, and record the answers in `context/environment.md`:**
- Which macOS the iMac Pro can run (Apple drops older Intel Macs from new macOS releases). Which Archicad versions support that macOS, and which Xcode the DevKit needs. If a target Archicad version (D-002) can't be installed on the iMac Pro, it can't be the Intel test machine for that version.
- Whether your Archicad licence allows installing on a second machine.

## Options

| Option | What you get | What it costs or changes | GUI? |
|---|---|---|---|
| **A. Laptop only** (default) | Everything in one place; the simplest setup. Intel builds can still be *compiled* on the laptop (universal), just not tested | Work stops when the laptop is closed or away; no Intel testing | Yes |
| **A+. Laptop + iMac Pro as Intel test machine** | Daily work on the laptop; the iMac Pro pulls the repo for Intel test passes when D-003 calls for them | Toolchain and Archicad on both machines; a little extra setup | Yes |
| **B. iMac Pro (or a Mac mini) as the always-on "project machine"** | The assistant, Archicad and builds running at home; connect from the laptop | Intel-only machine: day-to-day testing happens on x86_64, so arm64 needs passes on the laptop (the reverse of A+). Power and remote access | Yes: Screen Sharing shows the whole desktop |
| **C. Linux server or VPS for the assistant** | Planning, docs, reviews and code editing from anywhere, in a long-running session | Can't build or test. Code is pushed, then built and tested on a Mac or in CI | Partial: VS Code Remote-SSH + the Claude Code extension gives a GUI editor over SSH |
| **D. Cloud sessions** (Claude Code on the web, run against the GitHub repo) | Docs and planning sessions from any browser, no machine to maintain | Same limits as C; works only from what's pushed to GitHub | Yes (browser) |

**Recommendation:** start with **A**. Move to **A+** when D-003 says Intel matters (a universal build, or an Intel user). It costs little because the iMac Pro already exists. Pick **B** only if you want sessions to keep running while the laptop is away. Most Archicad users are moving to Apple Silicon, so a *new* always-on machine should be an Apple Silicon Mac mini; reusing the iMac Pro is fine while it's supported. Use **D** for the odd planning session away from home. **C** adds little for this project.

## Rules for the assistant when more than one machine is used

1. **Git is the only sync.** Pull at the start of every session (`git pull --ff-only`) and push at the end. Never rely on files that exist on one machine only.
2. **One machine works on a branch at a time.** The handoff names the machine for each session block, and "First thing next session" says where to continue if it matters.
3. **Machine facts are per machine** in `context/environment.md`: one section per hostname, including the chip (`uname -m`: `arm64` or `x86_64`). The session-start hook prints the hostname so the assistant knows where it is.
4. **Verification states the machine and architecture.** For example: "Built universal on the laptop; tested arm64 on the laptop, x86_64 on the iMac Pro: pending".
5. **Secrets, licences and certificates never travel through git.** Set them up on each machine separately.

## Setup notes

### A+ / B. Second Mac (iMac Pro or Mac mini)
1. Do `01-laptop-macos.md` on it. On the Intel iMac Pro, Homebrew installs to `/usr/local` instead of `/opt/homebrew`; the commands are otherwise the same.
2. Install the same Archicad versions and the same Xcode the DevKit needs. Record them in a new machine section in `context/environment.md`.
3. `gh auth login` on that machine, and clone the repo into the same relative location.
4. For B only: System Settings → General → Sharing → **Screen Sharing** on (and **Remote Login** if you want SSH). For access from outside the home network, use Tailscale (free personal tier) rather than opening router ports. Set Energy settings so it doesn't sleep during sessions or builds.

### C. Linux server
1. A small Ubuntu LTS machine or VPS. Create a normal user (not root) and log in with SSH keys only (`PasswordAuthentication no`).
2. Firewall: `sudo ufw allow OpenSSH && sudo ufw enable`; automatic security updates: `sudo apt install unattended-upgrades`.
3. Install `git`, `gh`, `ripgrep`, `tmux`, `python3`, then Claude Code per Anthropic's current Linux instructions.
4. `gh auth login`, clone the repo, and set the git identity as in `01-laptop-macos.md`.
5. GUI: on the laptop, install VS Code with the **Remote - SSH** extension. Connect to the server, open the repo folder, and use the Claude Code extension there.
6. Record in `context/environment.md` that this machine **can't build or test**, so the assistant never claims it did.
7. Optionally build on macOS in CI (T-005), so code edited on the server is at least compiled before it's tested on a Mac (macOS minutes count 10×, R-003).
