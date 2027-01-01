#!/usr/bin/env python3
"""Build the project-kit dashboard: a static site with one card per project.

Reads a registry (the Markdown table kept by skills/new-project/registry.sh, or any
file in the same format), parses each project's kit files and writes:

  <out>/index.html            the viewer (copied from dashboard/site/)
  <out>/data/projects.json    everything the viewer shows
  <out>/files/<id>/<path>.md  copies of each project's Markdown docs, for the docs tab

Read-only: it never writes into a project. Git details are read from each project's
own clone and skipped when the folder isn't a git work tree.

Usage: build.py --out DIR [--registry FILE] [--title TEXT] [--hide-paths] [--extra FILE]

--extra: a JSON object keyed by project name; each value is merged into that
project's data. "links": [{"label": ..., "href": ...}] shows as buttons on the
project page.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import shutil
import subprocess
import sys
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
    return re.sub(r"[*_`]", "", s).strip()


def git(path: Path, *args: str) -> str:
    try:
        r = subprocess.run(["git", "-C", str(path), *args], capture_output=True, text=True, timeout=20)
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


def status_of(row: dict) -> str:
    for k in ("Status", "status"):
        if k in row:
            return strip_md(row[k]).lower()
    return ""


def parse_project(name: str, path: Path, repo: str, what: str) -> dict:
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
    a = ap.parse_args()

    out = Path(a.out)
    extra = json.loads(read(Path(a.extra))) if a.extra else {}
    projects, seen = [], set()
    for name, path, repo, what in read_registry(Path(a.registry)):
        p = parse_project(name, path, repo, what)
        if isinstance(extra.get(name), dict):
            p.update({k: v for k, v in extra[name].items() if k not in ("id", "name")})
        while p["id"] in seen:
            p["id"] += "-2"
        seen.add(p["id"])
        projects.append(p)

    tmp = out.with_name(out.name + ".tmp")
    shutil.rmtree(tmp, ignore_errors=True)
    (tmp / "data").mkdir(parents=True)
    shutil.copy2(HERE / "site/index.html", tmp / "index.html")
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
