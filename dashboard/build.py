#!/usr/bin/env python3
"""Build the project-kit dashboard: a static site with one card per project.

Reads a registry (the Markdown table kept by skills/new-project/registry.sh, or any
file in the same format), parses each project's kit files and writes:

  <out>/index.html, *.js, *.css   the viewer (copied from dashboard/site/)
  <out>/theme.css             your own colours and fonts (--theme), or empty
  <out>/data/projects.json    everything the viewer shows
  <out>/files/<id>/<path>.md  copies of each project's Markdown docs, for the docs tab

Read-only: it never writes into a project. Git details are read from each project's
own clone and skipped when the folder isn't a git work tree.

Usage: build.py --out DIR [--registry FILE] [--title TEXT] [--hide-paths] [--extra FILE]
                [--theme FILE] [--github]

--extra: a JSON object keyed by project name; each value is merged into that
project's data. "links": [{"label": ..., "href": ...}] shows as buttons on the
project page.

--theme: a CSS file that redefines the variables at the top of site/map.css, for example
:root{--accent:#123456;--font:"My Font",sans-serif}
@media (prefers-color-scheme:dark){:root{--accent:#9db8d6}}
It loads last, so a colour set without the second line is also used in dark mode.

--github: ask GitHub, through the gh command, where each pull request's branch left main and
what was on it. A squashed branch is gone from Git, so without this the map only knows where
it landed. Skipped for a project when gh is missing, signed out or offline.
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import io
import json
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
MAX_DOC_BYTES = 512 * 1024
MAX_DOCS = 400
DOC_DIRS = ("docs", "context")
ROOT_DOCS = ("README.md", "PROJECT_STATUS.md", "AGENTS.md", "CHANGELOG.md")
SKIP_PARTS = {"node_modules", ".git", "vendor", ".next", "dist", "build", ".venv"}


# APP-PAY-05, APP-PAY-05.3, APP-PAY-05.3d, or the older T-012 (docs/process/naming.md in a project).
TASK_ID = re.compile(r"(?:[A-Z][A-Z0-9]+-[A-Z]+-\d{2,}[a-z]?(?:\.\d+[a-z]?)?|T-\d+)(?![A-Za-z0-9])")


def slug(name: str) -> str:
    s = re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")
    return s or "project"


def read(p: Path) -> str:
    try:
        return p.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def cells(line: str) -> list[str]:
    line = line.strip()
    if line.startswith("|"):
        line = line[1:]
    if line.endswith("|") and not line.endswith("\\|"):
        line = line[:-1]
    parts = re.split(r"(?<!\\)\|", line)
    return [c.strip().replace("\\|", "|") for c in parts]


def is_sep(line: str) -> bool:
    return bool(re.fullmatch(r"\s*\|?\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)*\|?\s*", line))


def tables(md: str) -> list[dict]:
    """Every Markdown table with the heading it sits under."""
    out, heading, lines, i = [], "", md.splitlines(), 0
    in_comment = False
    while i < len(lines):
        ln = lines[i]
        if "<!--" in ln and "-->" not in ln:
            in_comment = True
        if in_comment:
            if "-->" in ln:
                in_comment = False
            i += 1
            continue
        m = re.match(r"#{1,6}\s+(.*)", ln)
        if m:
            heading = m.group(1).strip()
        if ln.lstrip().startswith("|") and i + 1 < len(lines) and is_sep(lines[i + 1]):
            head = cells(ln)
            # Blank or repeated header cells (e.g. "| | |") would merge columns: name them by position.
            head = [h if h and head.count(h) == 1 else f"col{k}" for k, h in enumerate(head)]
            rows, j = [], i + 2
            while j < len(lines) and lines[j].lstrip().startswith("|"):
                c = cells(lines[j])
                rows.append({head[k] if k < len(head) else f"col{k}": c[k] for k in range(len(c))})
                j += 1
            out.append({"heading": heading, "columns": head, "rows": rows})
            i = j
            continue
        i += 1
    return out


def section(md: str, title_re: str) -> str:
    m = re.search(rf"(?m)^##\s+{title_re}.*$", md)
    if not m:
        return ""
    rest = md[m.end():]
    n = re.search(r"(?m)^##\s", rest)
    return rest[: n.start()] if n else rest


def items(text: str) -> list[str]:
    out = []
    for ln in text.splitlines():
        m = re.match(r"\s*(?:[-*]|\d+\.)\s+(.*)", ln)
        if m and not ln.startswith("    "):
            out.append(m.group(1).strip())
    return [x for x in out if x and not re.fullmatch(r"_?none[^_]*_?", x, re.I)]


def strip_md(s: str) -> str:
    s = re.sub(r"\[([^\]]+)\]\([^)]*\)", r"\1", s)
    # An underscore inside a word belongs to it: generate_report.py.
    return re.sub(r"[*`]|(?<![A-Za-z0-9])_+|_+(?![A-Za-z0-9])", "", s).strip()


def git(path: Path, *args: str) -> str:
    try:
        r = subprocess.run(["git", "-C", str(path), *args], capture_output=True, text=True,
                           encoding="utf-8", errors="replace", timeout=20)
        return r.stdout.strip() if r.returncode == 0 else ""
    except (OSError, subprocess.SubprocessError):
        return ""


def git_info(path: Path) -> dict | None:
    if git(path, "rev-parse", "--is-inside-work-tree") != "true":
        return None
    last = git(path, "log", "-1", "--format=%cs%x09%h%x09%s")
    date, sha, subject = (last.split("\t") + ["", "", ""])[:3]
    dirty = len([l for l in git(path, "status", "--porcelain").splitlines() if l.strip()])
    ab = git(path, "rev-list", "--left-right", "--count", "HEAD...@{u}")
    ahead, behind = (ab.split() + ["", ""])[:2] if ab else ("", "")
    return {
        "branch": git(path, "branch", "--show-current"),
        "lastCommitDate": date, "lastCommit": sha, "lastSubject": subject,
        "uncommitted": dirty,
        "ahead": int(ahead) if ahead.isdigit() else None,
        "behind": int(behind) if behind.isdigit() else None,
    }


HISTORY = 150       # commits of main on the map
OPEN_BRANCHES = 12
PULLS = """query($owner:String!,$name:String!){repository(owner:$owner,name:$name){
pullRequests(first:50,orderBy:{field:CREATED_AT,direction:DESC}){nodes{
number title state headRefName headRefOid baseRefName mergeCommit{oid}
first:commits(first:1){totalCount nodes{commit{parents(first:1){nodes{oid}}}}}
commits(last:20){nodes{commit{oid messageHeadline committedDate}}}}}}}"""


def pulls(path: Path) -> list[dict]:
    """The newest pull requests, or nothing when GitHub can't be asked."""
    try:
        r = subprocess.run(["gh", "api", "graphql", "-F", "owner={owner}", "-F", "name={repo}", "-f", "query=" + PULLS],
                           cwd=path, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=30,
                           env={**os.environ, "GH_PROMPT_DISABLED": "1"})
        return json.loads(r.stdout)["data"]["repository"]["pullRequests"]["nodes"] if r.returncode == 0 else []
    except (OSError, subprocess.SubprocessError, ValueError, KeyError, TypeError):
        return []


def main_ref(path: Path) -> str:
    """The branch everything merges into: the remote's default, or the local copy when that is further."""
    remote = git(path, "symbolic-ref", "--short", "refs/remotes/origin/HEAD")
    if remote:
        local = "refs/heads/" + remote.split("/", 1)[1]
        ahead = git(path, "rev-list", "--left-right", "--count", f"{remote}...{local}").split()
        return local if ahead and ahead[0] == "0" else "refs/remotes/" + remote
    for ref in ("refs/heads/main", "refs/heads/master"):
        if git(path, "rev-parse", "--verify", "--quiet", ref):
            return ref
    return git(path, "symbolic-ref", "HEAD")


def history(path: Path, prs: list[dict], tasks: list[dict]) -> dict | None:
    """The newest commits of main, and every branch that left it: merged ones and open ones."""
    main = main_ref(path)
    if not main or not git(path, "rev-parse", "--verify", "--quiet", main):
        return None
    name = re.sub(r"^refs/(heads|remotes/origin)/", "", main)
    tips = {}
    for line in git(path, "for-each-ref", "--sort=committerdate", f"--no-merged={main}",
                    "--format=%(objectname) %(refname)", "refs/heads", "refs/remotes/origin").splitlines():
        sha, ref = line.split(" ", 1)
        short = re.sub(r"^refs/(heads|remotes/origin)/", "", ref)
        if short not in ("HEAD", name):
            tips[short] = sha       # the newer of the local and the remote copy
    known, tags = {}, {}
    for line in git(path, "log", "--max-count=6000", "--decorate=full", "--format=%H%x1f%P%x1f%cI%x1f%D%x1f%s", main, *tips.values()).split("\n"):
        sha, parents, date, refs, subject = (line.split("\x1f", 4) + [""] * 5)[:5]
        known[sha] = (parents.split(), date, subject)
        tags[sha] = re.findall(r"tag: refs/tags/([^,]+)", refs)
    short = lambda sha, date, subject: {"sha": sha[:10], "date": date, "text": subject[:160]}

    def own(sha: str, stop) -> tuple[list, str]:
        """A branch's commits, oldest first, and the commit of main it left from."""
        out = []
        while sha in known and sha not in stop:
            out.append(sha)
            sha = (known[sha][0] or [""])[0]
        return out[::-1], sha

    chain = own(git(path, "rev-parse", main), ())[0]
    place = {sha: i for i, sha in enumerate(chain)}
    cut = max(0, len(chain) - HISTORY)
    ids = {i: t["id"] for t in tasks for i in [t["id"], *t["was"]]}
    by_pr = {}
    for t in tasks:
        for n in re.findall(r"(?<![\w/])#(\d+)", t.get("ref", "")):
            by_pr.setdefault(int(n), []).append(t["id"])

    def entry(label, title, pr, left, into, commits, count) -> dict:
        found = [ids[canon(x)] for x in re.findall(r"(?<![A-Za-z0-9])" + TASK_ID.pattern, f"{label} {label.upper()} {title}") if canon(x) in ids]
        return {"name": label, "title": title[:160], "pr": pr, "from": max(-1, place.get(left, -1) - cut),
                "into": None if into is None else into - cut, "commits": commits[-20:], "count": count,
                "tasks": list(dict.fromkeys(found or by_pr.get(pr, [])))}

    def from_pr(pr: dict, left: str, into) -> dict:
        nodes = [n["commit"] for n in pr["commits"]["nodes"]]
        first = pr["first"]["nodes"]
        parent = (first[0]["commit"]["parents"]["nodes"] or [{"oid": ""}])[0]["oid"] if first else ""
        # A branch that left another branch: follow it down to main where Git still has it.
        parent = own(parent, place)[1]
        if parent in place and (into is None or place[parent] < into):
            left = parent
        return entry(pr["headRefName"], pr["title"], pr["number"], left, into,
                     [short(c["oid"], c["committedDate"], c["messageHeadline"]) for c in nodes], pr["first"]["totalCount"])

    merged = {pr["mergeCommit"]["oid"]: pr for pr in prs if pr["state"] == "MERGED" and pr["mergeCommit"]}
    numbers, branches = {pr["number"] for pr in prs}, []
    for i, sha in enumerate(chain[cut:], cut):
        parents, _, subject = known[sha]
        before = chain[i - 1] if i else ""
        squash = re.search(r"\s*\(#(\d+)\)$", subject)
        if sha in merged:
            branches.append(from_pr(merged[sha], own(parents[1], place)[1] if len(parents) > 1 else before, i))
        elif len(parents) > 1:
            commits, left = own(parents[1], place)
            m = re.match(r"Merge pull request #(\d+) from [^/\s]+/(\S+)", subject)
            n = re.match(r"Merge (?:remote-tracking )?branch '([^']+)'", subject)
            if commits:
                label = m[2] if m else n[1] if n else ""
                branches.append(entry(label, known[commits[-1]][2] if m or n else subject, int(m[1]) if m else None, left, i,
                                      [short(c, *known[c][1:]) for c in commits], len(commits)))
        elif squash and int(squash[1]) not in numbers:
            # Squashed: Git only keeps the result. A pull request GitHub told us about landed
            # somewhere else, or not yet: then this commit only mentions it.
            branches.append(entry("", subject[:squash.start()], int(squash[1]), before, i, [], 0))

    opened, over = {}, {}       # a name can have had several pull requests
    for pr in prs:
        if pr["state"] == "OPEN":
            opened.setdefault(pr["headRefName"], pr)
        else:
            over.setdefault(pr["headRefName"], set()).update([pr["headRefOid"], *(c["commit"]["oid"] for c in pr["commits"]["nodes"])])
    tree, waiting = git(path, "rev-parse", main + "^{tree}"), []
    for label, sha in reversed(tips.items()):
        pr = opened.pop(label, None)
        # Left behind after a squash: its work is on main already.
        if not pr and (sha in over.get(label, ()) or git(path, "merge-tree", "--write-tree", main, sha) == tree):
            continue
        commits, left = own(sha, place)
        if commits:
            waiting.append(entry(label, pr["title"] if pr else known[sha][2], pr["number"] if pr else None, left, None,
                                 [short(c, *known[c][1:]) for c in commits], len(commits)))
        if len(waiting) == OPEN_BRANCHES:
            break
    waiting += [from_pr(pr, "", None) for pr in opened.values()]
    return {"main": name, "older": cut, "branches": branches + waiting[:OPEN_BRANCHES],
            "commits": [{**short(s, *known[s][1:]), **({"tags": tags[s]} if tags[s] else {})} for s in chain[cut:]]}


def status_of(row: dict) -> str:
    for k in ("Status", "status"):
        if k in row:
            return strip_md(row[k]).lower()
    return ""


def parse_project(name: str, path: Path, repo: str, what: str, prs: list[dict]) -> dict:
    p = {"id": slug(name), "name": name, "path": str(path), "repo": repo if repo not in ("", "-") else "",
         "what": what, "exists": path.is_dir()}
    if not p["exists"]:
        return p
    status_md = read(path / "PROJECT_STATUS.md")
    handoff_md = read(path / "context/SESSION-HANDOFF.md")
    tracker_md = read(path / "docs/tracker.md")
    register_md = read(path / "docs/decision-register.md")
    p["kit"] = bool((path / "AGENTS.md").is_file() and handoff_md)

    if status_md:
        m = re.search(r"\*\*Last updated:\*\*\s*(.+)", status_md)
        p["lastUpdated"] = strip_md(m.group(1)) if m else ""
        facts = {}
        for t in tables(status_md)[:1]:
            for row in t["rows"]:
                vals = list(row.values())
                if len(vals) >= 2:
                    facts[strip_md(vals[0])] = vals[1]
        p["facts"] = facts
        p["inFlight"] = items(section(status_md, "In flight"))
        p["nextUp"] = items(section(status_md, "Next up"))
        p["waiting"] = items(section(status_md, "Waiting on"))
        p["risks"] = items(section(status_md, "Known risks"))
    if handoff_md:
        p["firstThing"] = items(section(handoff_md, "First thing next session"))
        m = re.search(r"\*\*Last updated:\*\*\s*([^·\n]+)", handoff_md)
        p["handoffUpdated"] = strip_md(m.group(1)) if m else ""

    if tracker_md:
        active, done, ideas = [], [], []
        for t in tables(tracker_md):
            h = t["heading"].lower()
            rows = [r for r in t["rows"] if TASK_ID.match(strip_md(next(iter(r.values()), "")))]
            if h.startswith("done"):
                done += rows
            elif h.startswith("inbox") or h.startswith("ideas"):
                ideas += t["rows"]
            elif rows:
                for r in rows:
                    (done if status_of(r) == "done" else active).append(r)
        p["tracker"] = {"active": active, "done": done, "ideas": ideas}
        p["tasks"] = task_network(path, p["tracker"])
        p["areas"] = area_names(tracker_md)
        by = {}
        for r in active:
            s = status_of(r) or "todo"
            by[s] = by.get(s, 0) + 1
        p["counts"] = {"active": len(active), "done": len(done), "byStatus": by,
                       "owner": sum(1 for r in active if strip_md(r.get("Who", "")).lower() in ("owner", "both"))}
    if register_md:
        rows = []
        for t in tables(register_md):
            if "ID" in t["columns"] and any(c.startswith("Decision") for c in t["columns"]):
                rows += [r for r in t["rows"] if re.match(r"D-\d+", strip_md(r.get("ID", "")))]
        p["decisions"] = rows

    p["git"] = git_info(path)
    if p["git"]:
        p["history"] = history(path, prs, p.get("tasks", []))

    docs = []
    cands = [path / f for f in ROOT_DOCS if (path / f).is_file()]
    for d in DOC_DIRS:
        if (path / d).is_dir():
            for f in sorted((path / d).rglob("*.md")):
                if not SKIP_PARTS.intersection(f.relative_to(path).parts):
                    cands.append(f)
    for f in cands:
        if len(docs) >= MAX_DOCS:
            break
        try:
            size = f.stat().st_size
        except OSError:
            continue
        if size > MAX_DOC_BYTES or f.is_symlink():
            continue
        docs.append(str(f.relative_to(path)))
    p["docs"] = docs
    p["roadmap"] = "docs/roadmap.md" if (path / "docs/roadmap.md").is_file() else ""
    return p


# A branch in another repo, a path or "D-012" in a longer word is not a task.
IN_TEXT = re.compile(r"(?<![A-Za-z0-9/.:_-])(?:%s|D-\d+)" % TASK_ID.pattern)


def canon(task: str) -> str:
    return re.sub(r"^(T|D)-0*(\d+)$", lambda m: f"{m[1]}-{int(m[2]):03d}", task)


def column(row: dict, *names: str) -> str:
    for k, v in row.items():
        if k.lower() in names:
            return v
    return ""


def picker(path: Path) -> dict:
    """What the kit's next-task.sh works out for each open task: the only ranking there is."""
    script = HERE.parent / "skills/new-project/template/scripts/next-task.sh"
    try:
        r = subprocess.run(["bash", str(script), "--root", str(path), "--tsv"], capture_output=True, text=True,
                           encoding="utf-8", errors="replace", timeout=30)
    except (OSError, subprocess.SubprocessError):
        return {}
    if r.returncode:
        return {}
    return {canon(x["id"]): x for x in csv.DictReader(io.StringIO(r.stdout), delimiter="\t", quoting=csv.QUOTE_NONE)}


def task_network(path: Path, tracker: dict) -> list[dict]:
    """Every task with its area, what it needs and whether it can start, for the map."""
    picked, tasks, alias = picker(path), {}, {}
    for finished, rows in ((True, tracker["done"]), (False, tracker["active"])):
        for row in rows:
            cell = strip_md(row.get("ID") or next(iter(row.values()), ""))
            m = TASK_ID.match(cell)
            if not m:
                continue
            tid = canon(m[0])
            was = [canon(x) for x in TASK_ID.findall(cell[m.end():])] if "(was " in cell else []
            alias.update({w: tid for w in was})
            parts = tid.split("-")
            kind = strip_md(column(row, "type")).lower()
            t = {"id": tid, "title": strip_md(column(row, "item", "task", "title")), "done": finished,
                 "area": parts[1] if len(parts) == 3 else "", "type": kind, "was": was,
                 "needs": [], "decisions": []}
            if finished:
                t["date"] = strip_md(column(row, "done (date)", "done", "date"))
            else:
                p = picked.get(tid, {})
                needs = column(row, "needs", "depends on")
                t.update({
                    "pri": strip_md(column(row, "pri", "priority")), "urgency": p.get("urgency", ""),
                    "due": p.get("due", "").strip("-"), "status": strip_md(column(row, "status")).lower(),
                    "who": strip_md(column(row, "who")).lower(), "state": p.get("state", ""),
                    "why": p.get("reason", ""), "rank": int(p["rank"]) if p.get("rank", "").isdigit() else None,
                    "branch": strip_md(column(row, "branch", "claimed by")), "needsText": needs,
                })
                for x in IN_TEXT.findall(needs):
                    t["decisions" if x.startswith("D-") else "needs"].append(canon(x))
            for name in ("link", "notes", "pr / sha"):
                text = column(row, name)
                if text:
                    t["ref" if name != "notes" else "notes"] = text
                t["decisions"] += [canon(x) for x in IN_TEXT.findall(strip_md(text)) if x.startswith("D-")]
            t["decisions"] = list(dict.fromkeys(t["decisions"]))
            note = f"docs/{'archive' if finished else 'tasks'}/{tid}.md"
            if (path / note).is_file():
                t["note"] = note
            tasks[tid] = t
    for t in tasks.values():
        t["needs"] = [n for n in dict.fromkeys(alias.get(n, n) for n in t["needs"]) if n != t["id"]]
    return list(tasks.values())


def area_names(md: str) -> dict:
    """The tracker's Areas table: {code: name}."""
    for t in tables(md):
        if [c.lower() for c in t["columns"][:2]] == ["code", "area"]:
            return {strip_md(r[t["columns"][0]]): strip_md(r.get(t["columns"][1], "")) for r in t["rows"]}
    return {}


def read_registry(reg: Path) -> list[tuple[str, Path, str, str]]:
    out = []
    for t in tables(read(reg)):
        for r in t["rows"]:
            vals = list(r.values())
            if len(vals) < 2:
                continue
            name = strip_md(vals[0])
            path = vals[1].strip().strip("`")
            repo = vals[2].strip() if len(vals) > 2 else ""
            what = vals[3].strip() if len(vals) > 3 else ""
            if name and path:
                out.append((name, Path(os.path.expanduser(path)), repo, what))
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True)
    ap.add_argument("--registry", default=os.environ.get("PROJECT_KIT_REGISTRY", str(Path.home() / ".claude/project-kit/projects.md")))
    ap.add_argument("--title", default="Projects")
    ap.add_argument("--extra", help="JSON file: {project name: {field: value}} merged into the data, e.g. links")
    ap.add_argument("--hide-paths", action="store_true", help="leave local folder paths out of the data (for a shared server)")
    ap.add_argument("--theme", help="CSS file with your own colours and fonts")
    ap.add_argument("--github", action="store_true", help="read pull requests with gh, for the branches on the map")
    a = ap.parse_args()
    theme = Path(a.theme).expanduser() if a.theme else None
    if theme and not theme.is_file():
        ap.error(f"no such theme file: {theme}")

    out = Path(a.out)
    extra = json.loads(read(Path(a.extra))) if a.extra else {}
    projects, seen = [], set()
    rows = read_registry(Path(a.registry))
    ask = lambda row: pulls(row[1]) if a.github and (row[1] / ".git").exists() else []
    with ThreadPoolExecutor(12) as pool:
        answers = list(pool.map(ask, rows))
    for (name, path, repo, what), prs in zip(rows, answers):
        p = parse_project(name, path, repo, what, prs)
        if isinstance(extra.get(name), dict):
            p.update({k: v for k, v in extra[name].items() if k not in ("id", "name")})
        while p["id"] in seen:
            p["id"] += "-2"
        seen.add(p["id"])
        projects.append(p)

    tmp = out.with_name(out.name + ".tmp")
    shutil.rmtree(tmp, ignore_errors=True)
    (tmp / "data").mkdir(parents=True)
    for f in sorted((HERE / "site").iterdir()):
        if f.suffix in (".html", ".js", ".css"):
            shutil.copy2(f, tmp / f.name)
    (tmp / "theme.css").write_text(read(theme) if theme else "", encoding="utf-8")
    for p in projects:
        for rel in p.get("docs", []):
            dest = tmp / "files" / p["id"] / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(Path(p["path"]) / rel, dest)
        if a.hide_paths:
            p.pop("path", None)
    data = {"title": a.title, "built": dt.datetime.now().astimezone().isoformat(timespec="minutes"), "projects": projects}
    (tmp / "data/projects.json").write_text(json.dumps(data, indent=1, ensure_ascii=False), encoding="utf-8")
    shutil.rmtree(out, ignore_errors=True)
    tmp.rename(out)
    kit = sum(1 for p in projects if p.get("kit"))
    print(f"dashboard: {len(projects)} projects ({kit} on the kit) → {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
