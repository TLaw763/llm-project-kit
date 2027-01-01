#!/usr/bin/env python3
"""Brings a project that is already on the kit up to this plugin's version.

  update.py plan  [DIR ...|--all]   show what would change; writes nothing anywhere
                                    (--all: every registered project, a few lines each)
  update.py apply DIR               prepare the update on a new branch, in its own worktree
  update.py rename DIR --map FILE   preview new IDs for the tasks of the project in DIR;
                                    with --write, change the files
  update.py snapshot [--check]      kit maintainers: record the template as a release

Options for plan and apply:
  --status OLD=NEW   replace a tracker status the kit doesn't know (repeat for each one)
  --base REF         start from REF instead of the remote's main branch
  --from VERSION     the kit version the project is on, if it can't be worked out
  --name NAME        the project's name as written in its AGENTS.md
  --code CODE        the project code for task IDs, if its tracker doesn't name one yet
Options for apply:
  --worktree DIR     where to put the worktree (default: a new temporary folder)
  --no-fetch         don't fetch first

plan and apply read the project's committed files on its main branch, not the working folder, so
uncommitted work and other branches don't matter and are never touched. apply doesn't
commit, push or merge. Exit codes: 0 fine, 1 error, 2 wrong usage, 3 something needs an
answer (nothing was changed) or a conflict to resolve (the worktree is ready).

rename works on the files in DIR, normally the worktree that apply made. FILE has one line per
task, tab-separated: old ID, new ID and, if the title should change, the new title. Everything
is checked before the first file is written, and it doesn't commit.
"""
from __future__ import annotations

import argparse
import difflib
import json
import os
import posixpath
import re
import subprocess
import sys
import tempfile
from collections import OrderedDict, namedtuple
from datetime import date, datetime, timedelta, timezone

HERE = os.path.dirname(os.path.abspath(__file__))
PLUGIN = os.path.dirname(os.path.dirname(HERE))
NEW_PROJECT = os.path.join(PLUGIN, "skills", "new-project")
TEMPLATE = os.path.join(NEW_PROJECT, "template")
HISTORY = os.path.join(NEW_PROJECT, "history")

STAMP = ".project-kit"
TRACKER = "docs/tracker.md"
REGISTER = "docs/decision-register.md"
HANDOFF = "context/SESSION-HANDOFF.md"
SETTINGS = ".claude/settings.json"
# Filled in by each project: added when missing, never changed.
OWN = {"README.md", "PROJECT_STATUS.md", REGISTER, "docs/product-scope.md",
       "docs/architecture.md", "docs/roadmap.md"}
# APP-PAY-05, APP-PAY-05.3 or APP-PAY-05.3d; and the older T-012.
NEW_ID = r"[A-Z][A-Z0-9]+-[A-Z]+-\d{2,}[a-z]?(?:\.\d+[a-z]?)?(?![A-Za-z0-9])"
ANY_ID = r"(?:%s|T-\d+)" % NEW_ID
CODE_LINE = r"(?m)^[ \t]*\*\*Project code:\*\*[ \t`]*([A-Z][A-Z0-9]+)"
STATUSES = ("todo", "in progress", "blocked", "review", "owner-test", "done")

Item = namedtuple("Item", "path action note data")
# action: add, replace, merge, conflict, keep (edited, and the kit has nothing new), removed


class Stop(Exception):
    """Can't go on; nothing has been changed."""


def is_own(path):
    return path in OWN or (path.startswith("context/") and path != HANDOFF)


def vkey(version):
    numbers = [int(n) for n in re.findall(r"\d+", version)[:3]]
    return tuple(numbers + [0] * (3 - len(numbers))) if numbers else ()


def read(path):
    with open(path, "rb") as f:
        return f.read()


# --- The kit's released files ------------------------------------------------------------

class Kit:
    def __init__(self):
        with open(os.path.join(PLUGIN, ".claude-plugin", "plugin.json"), encoding="utf-8") as f:
            self.version = json.load(f)["version"]
        self.template = self.load(TEMPLATE)
        self.versions = sorted(os.listdir(HISTORY), key=vkey)
        self.changed = {v: self.load(os.path.join(HISTORY, v)) for v in self.versions}

    @staticmethod
    def load(root):
        """{path in a project: contents} of a template folder."""
        files = {}
        for folder, _, names in os.walk(root):
            for name in names:
                full = os.path.join(folder, name)
                path = os.path.relpath(full, root).replace(os.sep, "/")
                files[".gitignore" if path == "gitignore" else path] = read(full)
        return files

    def release(self, version):
        """Every file as it was in that version."""
        files = {}
        for v in self.versions:
            if vkey(v) <= vkey(version):
                files.update(self.changed[v])
        return files

    def past(self, path, upto=None):
        """The released contents of one file, oldest first."""
        return [self.changed[v][path] for v in self.versions
                if path in self.changed[v] and (upto is None or vkey(v) <= vkey(upto))]


def render(data, name, code, day=None):
    data = data.replace(b"{{PROJECT_NAME}}", name.encode()).replace(b"{{PROJECT_CODE}}", code.encode())
    return data.replace(b"{{DATE}}", (day or date.today().isoformat()).encode())


# --- The project, read from git ----------------------------------------------------------

def git(folder, *args, check=True):
    p = subprocess.run(["git", "-C", folder] + list(args), stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if check and p.returncode:
        raise Stop("git %s failed: %s" % (args[0], p.stderr.decode(errors="replace").strip()))
    return p


def out(folder, *args):
    """The command's output, or "" when it fails."""
    p = git(folder, *args, check=False)
    return p.stdout.decode(errors="replace").strip() if p.returncode == 0 else ""


class Project:
    def __init__(self, folder, base=None, fetch=False):
        self.dir = os.path.abspath(folder)
        if not os.path.isdir(self.dir):
            raise Stop("the folder is missing on this machine")
        if out(self.dir, "rev-parse", "--is-inside-work-tree") != "true":
            raise Stop("not a git repository, so there is no safe way to undo an update; commit it to git first")
        self.prefix = out(self.dir, "rev-parse", "--show-prefix")
        remotes = out(self.dir, "remote").split()
        self.remote = "origin" if "origin" in remotes else (remotes[0] if remotes else "")
        if fetch and self.remote:
            git(self.dir, "fetch", "-q", "--prune", self.remote)
        self.base, self.main = base or self.find_base(), ""
        self.commit = out(self.dir, "rev-parse", "--verify", "-q", self.base + "^{commit}")
        if not self.commit:
            raise Stop("no commit at %s" % self.base)
        self.modes, self.shas, self.cache = {}, {}, {}
        tree = self.commit + ":" + self.prefix if self.prefix else self.commit
        for entry in git(self.dir, "ls-tree", "-r", "-z", "--full-tree", tree).stdout.decode("utf-8", "surrogateescape").split("\0"):
            if entry:
                meta, path = entry.split("\t", 1)
                self.modes[path], _, self.shas[path] = meta.split()

    def find_base(self):
        names = []
        if self.remote:
            head = out(self.dir, "symbolic-ref", "-q", "refs/remotes/%s/HEAD" % self.remote)
            names = ([head[len("refs/remotes/"):]] if head else []) + [self.remote + "/main", self.remote + "/master"]
        for name in names + ["main", "master"]:
            if out(self.dir, "rev-parse", "--verify", "-q", name + "^{commit}"):
                return name
        raise Stop("can't find its main branch; name it with --base")

    def has(self, path):
        return path in self.shas

    def read(self, path):
        if self.has(path) and path not in self.cache:
            self.cache[path] = git(self.dir, "cat-file", "blob", self.shas[path]).stdout
        return self.cache.get(path)

    def odd(self, path):
        """Why a path can't be written safely: a symlink or a submodule on the way, or a file
        where a folder is needed."""
        parts = path.split("/")
        for i in range(1, len(parts)):
            if "/".join(parts[:i]) in self.modes:
                return "%s is not a normal folder" % "/".join(parts[:i])
        if self.modes.get(path, "100644")[:3] != "100":
            return "it's a symlink or submodule"
        if any(p.startswith(path + "/") for p in self.modes):
            return "it's a folder"
        return ""

    def line_dates(self, path):
        """{line number: the day that line last changed}"""
        days, number, stamp = {}, 0, 0
        blame = git(self.dir, "blame", "--line-porcelain", self.commit, "--", path, check=False)
        for line in blame.stdout.decode(errors="replace").split("\n"):
            m = re.match(r"[0-9a-f]{40,} \d+ (\d+)", line)
            if m:
                number = int(m.group(1))
            elif line.startswith("author-time "):
                stamp = int(line.split()[1])
            elif line.startswith("author-tz "):
                z = line.split()[1]
                offset = timedelta(hours=int(z[1:3]), minutes=int(z[3:5])) * (-1 if z[0] == "-" else 1)
                days[number] = datetime.fromtimestamp(stamp, timezone(offset)).date().isoformat()
        return days

    def task_branches(self):
        """Branches with a task number that aren't merged into the main branch."""
        names = out(self.dir, "for-each-ref", "--no-merged", self.commit, "--format=%(refname)",
                    "refs/heads", "refs/remotes").split("\n")
        found = set()
        for name in names:
            name = re.sub(r"^refs/(heads|remotes/[^/]*)/", "", name)
            if re.search(r"(^|/)([Tt]-\d+|%s)" % NEW_ID, name):
                found.add(name)
        return sorted(found)


# --- Merging -----------------------------------------------------------------------------

def merge_text(ours, base, theirs):
    """Three-way merge. Returns the text and the number of conflicts, marked in the text."""
    crlf = b"\r\n" in ours
    if crlf:
        ours = ours.replace(b"\r\n", b"\n")
    with tempfile.TemporaryDirectory() as tmp:
        names = []
        for name, data in (("ours", ours), ("base", base), ("theirs", theirs)):
            names.append(os.path.join(tmp, name))
            with open(names[-1], "wb") as f:
                f.write(data)
        p = subprocess.run(["git", "merge-file", "-p", "-L", "this project", "-L", "old kit", "-L", "new kit"] + names,
                           stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if p.returncode < 0 or p.returncode > 127:
        raise Stop("git merge-file failed: " + p.stderr.decode(errors="replace").strip())
    return (p.stdout.replace(b"\n", b"\r\n") if crlf else p.stdout), p.returncode


def merge_json(ours, base, theirs, where=""):
    """Three-way merge of JSON values. Returns the value and the places that clash (where the
    project's value is kept)."""
    if ours == theirs or theirs == base:
        return ours, []
    # A rule that asks or refuses is never dropped from an edited file, even if the kit dropped it.
    strict = where.endswith((".ask", ".deny")) and isinstance(ours, list)
    if ours == base and not strict and not isinstance(ours, dict):
        return theirs, []
    if isinstance(ours, dict) and isinstance(theirs, dict):
        base = base if isinstance(base, dict) else {}
        merged, clashes = OrderedDict(), []
        for key, value in ours.items():
            at = (where + "." + key).lstrip(".")
            if key in theirs:
                merged[key], more = merge_json(value, base.get(key), theirs[key], at)
                clashes += more
            elif key not in base or value != base[key] or key in ("ask", "deny"):
                merged[key] = value
        for key, value in theirs.items():
            if key not in ours and key not in base:
                merged[key] = value
        return merged, clashes
    if isinstance(ours, list) and isinstance(theirs, list):
        base = base if isinstance(base, list) else []
        if all(isinstance(x, str) for x in ours + base + theirs):
            merged = [x for x in ours if strict or x in theirs or x not in base]
            for i, x in enumerate(theirs):
                if x not in merged and x not in base:
                    before = [merged.index(y) for y in theirs[:i] if y in merged]
                    merged.insert(before[-1] + 1 if before else len(merged), x)
            return merged, []
    return ours, [where or "the whole file"]


def merge_settings(ours, base, theirs):
    try:
        text = ours.decode("utf-8")
        mine = json.loads(text, object_pairs_hook=OrderedDict)
    except ValueError:
        return ours, ["it isn't valid JSON"]
    merged, clashes = merge_json(mine, json.loads(base), json.loads(theirs, object_pairs_hook=OrderedDict))
    if merged == mine:
        return ours, clashes
    indent = re.search(r"\n([ \t]+)\S", text)
    return (json.dumps(merged, indent=indent.group(1) if indent else 2, ensure_ascii=False) + "\n").encode(), clashes


# --- The tracker -------------------------------------------------------------------------

def split_row(line):
    line = line.strip().replace("\\|", "\x01")
    line = line[1:] if line.startswith("|") else line
    line = line[:-1] if line.endswith("|") else line
    return [c.strip().replace("\x01", "\\|") for c in line.split("|")]


def join_row(cells):
    return "|" + "".join(" %s |" % c if c else " |" for c in cells)


def plain(cell):
    return re.sub(r"[*`]", "", re.sub(r"\[([^][]*)\]\([^()]*\)", r"\1", cell)).strip()


def task_id(cell):
    m = re.match(ANY_ID, plain(cell))
    return m.group(0) if m else ""


Table = namedtuple("Table", "head rows columns id status")


def task_tables(lines):
    """The tables that list open tasks, read the way next-task.sh reads them: everything that
    isn't under a Done, Inbox or Ideas heading."""
    tables, section, level = [], "active", 0
    fence = comment = False
    prev = current = None
    for i, line in enumerate(lines):
        if re.match(r"[ \t]*```", line):
            fence, prev, current = not fence, None, None
        elif fence:
            pass
        elif comment:
            comment = "-->" not in line
        elif "<!--" in line and "-->" not in line:
            comment, prev, current = True, None, None
        elif not line.lstrip().startswith("|"):
            prev = current = None
            m = re.match(r"(#+)[ \t]+(.*)", line)
            if m:
                depth, title = len(m.group(1)), plain(m.group(2)).lower()
                if title.startswith("done"):
                    section, level = "done", depth
                elif title.startswith(("inbox", "ideas")):
                    section, level = "ideas", depth
                elif depth <= level or level == 0:
                    section, level = "active", 0
        elif current:
            current.rows.append(i)
        elif prev is not None and re.match(r"[-:| \t\r]+$", line) and "-" in line:
            columns = [plain(c).lower() for c in split_row(lines[prev])]
            # Without an ID column, the first one holds the number.
            current = Table(prev, [], columns, columns.index("id") if "id" in columns else 0,
                            columns.index("status") if "status" in columns else None)
            if section == "active" and current.status is not None:
                tables.append(current)
        else:
            prev = i
    return [t for t in tables if "id" in t.columns or any(task_id(split_row(lines[i])[0]) for i in t.rows)]


def missing_columns(columns):
    """[(position, title)] of the 1.3.0 columns this table doesn't have."""
    def find(*names):
        return next((columns.index(n) for n in names if n in columns), None)

    pri = find("pri", "priority")
    who = find("who")
    status = columns.index("status")
    first = pri if pri is not None else status - 1
    second = who if who is not None else status
    found = []
    if find("urgency") is None:
        found.append((first + 1, "Urgency"))
    if find("due", "due date") is None:
        found.append((first + 1, "Due"))
    if find("needs", "depends on") is None:
        found.append((second + 1, "Needs"))
    if find("branch", "claimed by") is None:
        found.append((second + 1, "Branch"))
    return found


def check_tracker(text, register):
    """What the kit's own next-task.sh says about a tracker: unknown statuses, done tasks that
    are still under Active, and its warnings."""
    with tempfile.TemporaryDirectory() as tmp:
        os.mkdir(os.path.join(tmp, "docs"))
        for name, data in ((TRACKER, text.encode("utf-8", "surrogateescape")), (REGISTER, register or b"")):
            with open(os.path.join(tmp, *name.split("/")), "wb") as f:
                f.write(data)
        p = subprocess.run(["bash", os.path.join(TEMPLATE, "scripts", "next-task.sh"), "--root", tmp, "--check"],
                           stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    unknown, done, warnings = OrderedDict(), [], []
    for line in p.stdout.decode("utf-8", "surrogateescape").split("\n"):
        m = re.match(r"FAIL: (%s) has an unknown status: (.*)" % ANY_ID, line)
        if m:
            unknown[m.group(1)] = m.group(2)
        elif re.match(r"FAIL: %s is done but" % ANY_ID, line):
            done.append(line.split()[1])
        elif line.startswith("FAIL: "):
            warnings.append(line[len("FAIL: "):])
        elif line.startswith("warn: "):
            warnings.append(line[len("warn: "):])
    if p.returncode and not (unknown or done or warnings):
        raise Stop("next-task.sh can't read the tracker: " + p.stderr.decode(errors="replace").strip())
    return unknown, done, warnings


class Tracker:
    """Works out the converted tracker."""

    def __init__(self, ours, base, theirs, register, statuses, dates):
        self.conflicts, self.notes, self.questions, self.done, self.warnings = 0, [], OrderedDict(), [], []
        crlf = b"\r\n" in ours
        text = ours.decode("utf-8", "surrogateescape").replace("\r\n", "\n")
        self.before = text
        lines = text.split("\n")
        tables = task_tables(lines)
        if not tables:
            self.notes.append("has no table of tasks with a Status column: nothing converted")
        where, twice = {}, set()
        for t in tables:
            for i in t.rows:
                cells = split_row(lines[i])
                task = task_id(cells[t.id]) if len(cells) > t.id else ""
                if task in where:
                    twice.add(task)
                where[task] = (i, t)
        twice.discard("")
        for task in sorted(twice):
            self.notes.append("%s is under Active more than once: its status and place are left as they are; fix it by hand" % task)

        # Statuses first, on the rows as they are.
        self.unknown, _, _ = check_tracker(text, register)
        for task, status in self.unknown.items():
            if task in twice or task not in where:
                continue
            new = statuses.get(status.lower())
            if not new:
                self.questions.setdefault(status, []).append(task)
                continue
            i, t = where[task]
            cells = split_row(lines[i])
            # A longer status says something the new one doesn't, so it stays beside it.
            cells[t.status] = new if " " not in status else "%s (was: %s)" % (new, status)
            lines[i] = join_row(cells)
            self.notes.append("%s: status %s becomes %s" % (task, status, new))
        self.mapped = "\n".join(lines)

        added = []
        for t in tables:
            new = missing_columns(t.columns)
            if not new:
                continue
            added += [title for _, title in new if title not in added]
            for i in [t.head, t.head + 1] + t.rows:
                cells = split_row(lines[i])
                if len(cells) > len(t.columns) and i in t.rows:
                    self.notes.append("line %d has more cells than the header (an unescaped | in the text?): check it" % (i + 1))
                cells += [""] * (len(t.columns) - len(cells))
                for at, title in reversed(new):
                    cells.insert(at, title if i == t.head else "---" if i == t.head + 1 else "")
                lines[i] = "|" + "|".join(cells) + "|" if i == t.head + 1 else join_row(cells)
        if added:
            self.notes.append("columns added: " + ", ".join(added))
        _, done, _ = check_tracker("\n".join(lines), register)
        for task in done:
            if task in twice or task not in where:
                continue
            i, t = where[task]
            cell = dict(zip((plain(c).lower() for c in split_row(lines[t.head])), split_row(lines[i])))
            # "done (2026-12-01, by Sam)": the date it gives wins, and the rest goes in the reference.
            said = re.search(r"\d{4}-\d\d-\d\d", cell["status"])
            rest = re.sub(r"(?i)^done\b|\d{4}-\d\d-\d\d", "", plain(cell["status"])).strip(" ()[],;:.-–—")
            ref = rest or cell.get("link", "")
            self.done.append((task, said.group(0) if said else dates.get(i + 1, ""), "the tracker" if said else "git",
                              ref if ref and "|" not in ref and not ref.startswith("-") else "-"))

        # The pin line, then the text above the first task list ("How to use").
        active = next((i for i, l in enumerate(lines) if re.match(r"##[ \t]+Active\b", l)), None)
        if active is None:
            self.notes.append("has no '## Active' heading: the pin line and the how-to text are not updated")
        else:
            if not any(re.match(r"[ \t]*\*\*Pin:\*\*", l) for l in lines):
                lines[active + 1:active + 1] = ["", "**Pin:** _none_"]
                self.notes.append("pin line added")
            head, self.conflicts = self.merge_head("\n".join(lines[:active]) + "\n", base, theirs)
            lines[:active] = head.split("\n")[:-1]
        text = "\n".join(lines)
        self.compare(text)
        _, _, self.warnings = check_tracker(text, register)
        self.changed = text != self.before
        self.data = (text.replace("\n", "\r\n") if crlf else text).encode("utf-8", "surrogateescape")

    @staticmethod
    def merge_head(ours, base, theirs):
        def head(data):
            return data.decode("utf-8").split("\n## Active", 1)[0].encode() + b"\n"
        # The project code and areas come right above the task list, where a project's own text often
        # ends. A tracker without them gets that section as a whole, so the two don't clash.
        new, section = head(theirs), b""
        at = new.find(b"\n## Project code and areas\n")
        if at >= 0 and not re.search(CODE_LINE, ours):
            new, section = new[:at] + b"\n", new[at:]
        merged, conflicts = three_way(ours.encode("utf-8", "surrogateescape"), [head(b) for b in base], new)
        if section:
            merged = merged.rstrip(b"\n") + b"\n" + section
        return merged.decode("utf-8", "surrogateescape"), conflicts

    def compare(self, text):
        """Every cell that was in a table must still be there, in the same order."""
        def cells(source):
            lines = source.split("\n")
            start = next((i for i, l in enumerate(lines) if re.match(r"##[ \t]+Active\b", l)), 0)
            rows = [split_row(l) for l in lines[start:] if l.lstrip().startswith("|") and not re.match(r"[-:| \t]+$", l)]
            return [[c for c in r if c and c not in ("Urgency", "Due", "Needs", "Branch")] for r in rows]
        if cells(self.mapped) != cells(text):
            raise Stop("converting the tracker would lose something; it was left alone (please report this as a kit bug)")


def alike(ours, other):
    """How much of an edited file is the same as a released one, from 0 to 1."""
    ours = ours.replace(b"\r\n", b"\n")
    if ours == other:
        return 1.0
    return difflib.SequenceMatcher(None, ours.split(b"\n"), other.split(b"\n"), autojunk=False).ratio()


def closest(ours, candidates):
    """The released text an edited file most likely started from."""
    return max(candidates, key=lambda other: alike(ours, other))


def three_way(ours, bases, theirs):
    """Merges the kit's changes since the closest of these bases into an edited file."""
    same = ours.replace(b"\r\n", b"\n")
    if same == theirs:
        return ours, 0
    if same in bases:
        return theirs, 0
    base = closest(ours, bases)
    return (ours, 0) if base == theirs else merge_text(ours, base, theirs)


# --- The plan ----------------------------------------------------------------------------

def move_links(text, old, new):
    """Relative links in a file that moves from folder old to folder new."""
    def fix(m):
        target = m.group(2)
        if re.match(r"[A-Za-z][A-Za-z0-9+.-]*:|[/#<?]", target):
            return m.group(0)
        path, tail = re.match(r"([^#?]*)(.*)", target).groups()
        moved = posixpath.relpath(posixpath.join(old, path), new) + ("/" if path.endswith("/") else "")
        return m.group(1) + moved + tail
    return re.sub(r"(\]\()([^() \t\r\n]+)", fix, text)


class Plan:
    def __init__(self, kit, project, args):
        self.kit, self.project = kit, project
        self.items, self.problems, self.todo, self.notes, self.tracker = [], [], [], [], None
        if not project.has("AGENTS.md") or not project.has(HANDOFF):
            raise Stop("not on the kit at %s (no AGENTS.md with %s there). If it was added on a branch, merge that first; "
                       "otherwise use the new-project skill" % (project.base, HANDOFF))
        stamp = dict(re.findall(r"^(\w+):[ \t]*(.*?)[ \t\r]*$", (project.read(STAMP) or b"").decode("utf-8", "replace"), re.M))
        self.name = args.name or stamp.get("name") or self.find_name()
        self.code = self.find_code(args.code)
        self.recorded = stamp.get("version", "")
        self.version = args.from_version or self.recorded or self.detect()
        if not vkey(self.version):
            raise Stop("not a version: " + self.version)
        if vkey(self.version) > vkey(kit.version):
            raise Stop("it is on kit %s, newer than the installed plugin (%s): update the plugin first" % (self.version, kit.version))
        self.old = {p: self.fill(d) for p, d in kit.release(self.version).items()}
        for path in sorted(kit.template):
            self.look(path, self.fill(kit.template[path]), args)
        self.changes = [i for i in self.items if i.action in ("add", "replace", "merge", "conflict") and i.data is not None]
        self.conflicts = [i for i in self.items if i.action == "conflict"]
        self.current = not self.changes and not self.conflicts and self.recorded == kit.version and not (self.tracker and self.tracker.done)

    def fill(self, data):
        return render(data, self.name, self.code)

    def find_code(self, asked):
        """The project code: what the tracker says, or one no other registered project uses."""
        self.unranked = False
        m = re.search(CODE_LINE, (self.project.read(TRACKER) or b"").decode("utf-8", "replace"))
        if m:
            return m.group(1)
        script = os.path.join(NEW_PROJECT, "project-code.sh")
        p = subprocess.run(["bash", script] + (["used"] if asked else ["suggest", self.name]) + [self.project.dir],
                           stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        said = p.stdout.decode("utf-8", "replace")
        if p.returncode:
            raise Stop("no project code: " + p.stderr.decode(errors="replace").strip())
        code = asked or said.strip()
        if not re.match(r"[A-Z][A-Z0-9]+$", code):
            raise Stop("a project code is two or more capital letters, such as APP (got: %s)" % code)
        for line in said.splitlines() if asked else []:
            if line.split("\t")[0] == code:
                raise Stop("the project code %s is already used by %s" % (code, line.split("\t")[1]))
        self.unranked = True
        self.todo.append("hold the ranking session and give the tasks their new IDs (the skill's step 4); project code: %s" % code)
        return code

    def find_name(self):
        for path, pattern in (("AGENTS.md", r"collaborator on \*\*(.+?)\*\*"),
                              ("context/lessons.md", r"^# Project lessons: how to work on (.+?)\s*$"),
                              ("PROJECT_STATUS.md", r"^\| \*\*Project\*\* \| ([^:|]+):")):
            m = re.search(pattern, (self.project.read(path) or b"").decode("utf-8", "replace"), re.M)
            if m:
                return m.group(1)
        return os.path.basename(self.project.dir)

    def detect(self):
        """The release whose files are most like the project's. The older one wins a tie, so that a
        file it never had is added rather than taken for deleted."""
        mine = {p: self.project.read(p) for p in self.kit.template if not is_own(p) and p not in (TRACKER, HANDOFF)}
        likeness = {}   # (path, released contents): 0 to 1; files that are mostly different count as 0
        best = (0.0, "")
        for v in self.kit.versions:
            files = {p: d for p, d in self.kit.release(v).items() if p in mine}
            score = 0.0
            for p, d in files.items():
                if mine[p] is None:
                    continue
                if (p, d) not in likeness:
                    r = alike(mine[p], self.fill(d))
                    likeness[p, d] = r if r > 0.6 else 0.0
                score += likeness[p, d]
            # The share, not the sum: a later release has more files, and an old project may have
            # been given those by running scaffold.sh again.
            if score / len(files) > best[0] + 1e-9:
                best = (score / len(files), v)
        score, version = best
        # Projects set up with a release score 0.9 and more; the edition before 1.0.0 scores 0.6.
        if score < 0.75:
            raise Stop("its files don't look like any release of the kit. If it is on the kit, name the version it started from with --from")
        return version

    def add(self, path, action, note="", data=None):
        self.items.append(Item(path, action, note, data))

    def look(self, path, new, args):
        project, old = self.project, self.old.get(path)
        odd = project.odd(path)
        if odd:
            if new != old:
                self.add(path, "conflict", odd + ": not changed; update it by hand")
            return
        ours = project.read(path)
        if ours is None:
            if old is None or (is_own(path) and path != "README.md") or path in (TRACKER, HANDOFF):
                self.add(path, "add", data=new)
            else:
                self.add(path, "removed")
            return
        if is_own(path):
            return
        if path == HANDOFF:
            return self.look_handoff(ours, new)
        # What the project may have started from. With a recorded version there is one answer.
        # Without one, any release can match exactly, but an edited file is only compared with
        # releases up to the project's version: comparing it with a newer one would hide changes.
        past = [self.fill(d) for d in self.kit.past(path)]
        bases = [self.fill(d) for d in self.kit.past(path, self.version)] or past
        if self.recorded and not args.from_version:
            past = bases = [old] if old is not None else []
        if path == TRACKER and ours.replace(b"\r\n", b"\n") not in past:
            return self.look_tracker(ours, bases, new, args)
        same = ours.replace(b"\r\n", b"\n")
        if same == new:
            return
        if same in past:
            return self.add(path, "replace", data=new)
        if old is None:
            return self.add(path, "conflict", "the project has its own file here, so it was not changed; the kit's is " + os.path.join(TEMPLATE, path))
        if path == SETTINGS:
            data, clashes = merge_settings(ours, closest(ours, bases), new)
            note = "clash at %s: the project's value is kept" % ", ".join(clashes) if clashes else ""
        else:
            data, clashes = three_way(ours, bases, new)
            note = "%d place%s marked with <<<<<<<" % (clashes, "" if clashes == 1 else "s") if clashes else ""
        if clashes:
            self.add(path, "conflict", note, data)
        else:
            self.add(path, "keep" if data == ours else "merge", data=None if data == ours else data)

    def look_tracker(self, ours, bases, new, args):
        t = Tracker(ours, bases, new, self.project.read(REGISTER), args.statuses, self.project.line_dates(TRACKER))
        self.tracker = t
        for status, tasks in t.questions.items():
            self.problems.append('the tracker has a status the kit doesn\'t know: "%s" (%s). Ask the owner, then pass --status "%s=todo" '
                                 '(or %s)' % (status, ", ".join(tasks), status, ", ".join(STATUSES[1:])))
        if t.conflicts:
            self.add(TRACKER, "conflict", "%d in the how-to text, marked with <<<<<<<" % t.conflicts, t.data)
        elif t.changed:
            self.add(TRACKER, "merge", data=t.data)

    def look_handoff(self, ours, new):
        # Since 1.3.0 it's a short summary; before, it was a list of sessions. The text itself says
        # which, so a project that was only half updated is handled too.
        text = ours.decode("utf-8", "surrogateescape")
        if self.recorded or not re.search(r"^## Sessions\b|\*\*Latest session:\*\*", text, re.M):
            return
        m = re.search(r"^\*\*Last updated:\*\*[ \t]*(\d{4}-\d\d-\d\d)", text, re.M)
        day = m.group(1) if m else date.today().isoformat()
        if ours.replace(b"\r\n", b"\n") in [render(d, self.name, self.code, day) for d in self.kit.past(HANDOFF)]:
            return self.add(HANDOFF, "replace", data=new)
        path, n = "docs/archive/%s-handoff.md" % day, 1
        while self.project.has(path):
            n += 1
            path = "docs/archive/%s-handoff-%d.md" % (day, n)
        if self.project.odd(path):
            return self.add(path, "conflict", self.project.odd(path) + ": the handoff was not archived")
        head = "# Handoff up to %s\n\nMoved word for word from `%s` when the project went to kit %s; only the links were adjusted.\n\n---\n\n" % (
            day, HANDOFF, self.kit.version)
        self.add(path, "add", "the old handoff", (head + move_links(text, "context", "docs/archive")).encode("utf-8", "surrogateescape"))
        self.todo.append("rewrite %s as a short project summary (the old text is in %s)" % (HANDOFF, path))

    def stamp(self):
        return ("# Written by the project kit; its update command reads this file. Commit it, don't edit it.\n"
                "version: %s\nname: %s\nupdated: %s\n" % (self.kit.version, self.name, date.today().isoformat())).encode()

    def brief(self):
        print("%s  (%s)" % (self.name, self.project.dir))
        if self.current:
            print("  kit %s: up to date" % self.version)
            return
        counts = ["%s %d" % (a, n) for a in ("add", "replace", "merge", "conflict")
                  for n in [sum(1 for i in self.items if i.action == a)] if n]
        print("  kit %s -> %s: %s" % (self.version, self.kit.version, ", ".join(counts) or "only the version is recorded"))
        for i in self.conflicts:
            print("  conflict: %s: %s" % (i.path, i.note))
        if self.tracker and self.tracker.done:
            print("  done tasks to move to Done: %d" % len(self.tracker.done))
        if self.unranked:
            print("  needs the owner: a ranking session, and new task IDs (suggested project code: %s)" % self.code)
        branches = self.project.task_branches()
        if branches:
            print("  unmerged task branches: " + ", ".join(branches))
        for text in self.problems:
            print("  NEEDS AN ANSWER: " + text)

    def show(self):
        p = self.project
        how = "" if self.recorded else " (worked out from its files)"
        print("%s  (%s)" % (self.name, p.dir))
        print("  kit version: %s%s, installed %s; read from %s at %s" % (self.version, how, self.kit.version, p.base, p.commit[:7]))
        if self.current:
            print("  up to date")
            return
        for action, title in (("add", "add"), ("replace", "replace, not edited by the project"),
                              ("merge", "merge, the project's edits stay"), ("conflict", "CONFLICT, to resolve"),
                              ("keep", "keep, edited by the project and nothing new from the kit"),
                              ("removed", "deleted by the project, not added back")):
            items = [i for i in self.items if i.action == action]
            if items:
                print("  %s (%d):" % (title, len(items)))
                for i in items:
                    print("    " + i.path + (": " + i.note if i.note else ""))
        t = self.tracker
        if t and (t.notes or t.done or t.warnings):
            print("  tracker:")
            for note in t.notes:
                print("    " + note)
            for task, day, source, _ in t.done:
                print("    %s is done: moves to Done%s, with its note and plan" % (task, ", dated %s from %s" % (day, source) if day else ""))
            for warning in t.warnings:
                print("    check: " + warning)
        for text in self.todo:
            print("  by hand afterwards: " + text)
        branches = p.task_branches()
        if branches:
            print("  unmerged task branches (they may conflict with the new tracker when they merge):")
            for b in branches:
                print("    " + b)
        if p.remote and p.base == p.remote + "/main":
            ahead = out(p.dir, "rev-list", "--count", p.base + "..main")
            if ahead not in ("", "0"):
                print("  note: local main has %s commit(s) that aren't pushed; they aren't in this update" % ahead)
        for text in self.problems:
            print("  NEEDS AN ANSWER: " + text)


# --- Commands ----------------------------------------------------------------------------

def registered():
    p = subprocess.run(["bash", os.path.join(NEW_PROJECT, "registry.sh"), "list"], stdout=subprocess.PIPE)
    return [split_row(line)[1].strip("`") for line in p.stdout.decode().splitlines() if len(split_row(line)) > 1]


def cmd_plan(kit, args):
    folders = registered() if args.all else args.dirs or ["."]
    stopped = open_points = False
    for n, folder in enumerate(folders):
        if n:
            print()
        try:
            plan = Plan(kit, Project(folder, args.base), args)
            plan.brief() if args.all else plan.show()
            if plan.problems or plan.conflicts:
                open_points = True
        except Exception as e:   # one project never hides the others
            print("%s\n  STOPPED: %s" % (folder, e if isinstance(e, Stop) else "a bug in this script: %r" % e))
            stopped = True
    return 1 if stopped else 3 if open_points else 0


def write(root, path, data):
    full = os.path.join(root, *path.split("/"))
    if not os.path.realpath(full).startswith(os.path.realpath(root) + os.sep):
        raise Stop("%s would be written outside the worktree" % path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    fresh = not os.path.exists(full)
    with open(full, "wb") as f:
        f.write(data)
    if fresh and path.endswith(".sh"):
        os.chmod(full, 0o755)


def cmd_apply(kit, args):
    if len(args.dirs) != 1 or args.all:
        raise Stop("apply takes one project folder at a time")
    project = Project(args.dirs[0], args.base, fetch=not args.no_fetch)
    plan = Plan(kit, project, args)
    plan.show()
    if plan.current:
        return 0
    if plan.problems:
        print("\nNothing was changed: answer the questions above first.")
        return 3
    branch = "chore/project-kit-" + kit.version
    refs = out(project.dir, "for-each-ref", "--format=%(refname)", "refs/heads", "refs/remotes").split("\n")
    if any(re.sub(r"^refs/(heads|remotes/[^/]*)/", "", r) == branch for r in refs):
        raise Stop("the branch %s already exists, so an update may be under way: finish that one, or delete the branch" % branch)
    made = not args.worktree
    folder = os.path.abspath(args.worktree) if args.worktree else os.path.join(tempfile.mkdtemp(prefix="project-kit-"), "update")
    if os.path.exists(folder):
        raise Stop("%s already exists" % folder)
    try:
        git(project.dir, "-c", "core.hooksPath=/dev/null", "worktree", "add", "-q", "--no-track", "-b", branch, folder, project.commit)
        root = os.path.join(folder, *project.prefix.strip("/").split("/")) if project.prefix else folder
        for item in plan.changes:
            write(root, item.path, item.data)
        write(root, STAMP, plan.stamp())
        failed, done = [], plan.tracker.done if plan.tracker else []
        # archive.sh works on the project it is in. The project's own copy may be edited or something
        # else entirely, so the kit's runs from a temporary copy beside it.
        archive = os.path.join(root, "scripts", ".project-kit-archive.sh")
        if done:
            write(root, "scripts/.project-kit-archive.sh", kit.template["scripts/archive.sh"])
        for task, day, _, ref in done:
            p = subprocess.run(["bash", archive, task, ref] + (["--date", day] if day else []),
                               cwd=root, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            if p.returncode:
                failed.append("%s was not moved to Done: %s" % (task, p.stderr.decode(errors="replace").strip()))
        if done:
            os.remove(archive)
    except BaseException:
        git(project.dir, "worktree", "remove", "--force", folder, check=False)
        git(project.dir, "branch", "-D", branch, check=False)
        if made and os.path.isdir(os.path.dirname(folder)) and not os.listdir(os.path.dirname(folder)):
            os.rmdir(os.path.dirname(folder))
        raise
    print("\nReady in a separate worktree; the project's own folder is untouched. Nothing is committed yet.")
    print("  worktree: " + folder)
    print("  branch:   %s, from %s" % (branch, project.base))
    print("  still to do:")
    for text in failed:
        print("    - " + text)
    for item in plan.conflicts:
        print("    - resolve %s: %s" % (item.path, item.note))
    for text in plan.todo:
        print("    - " + text)
    print("    - read `git diff`, run `bash scripts/check-context.sh`, commit" + (", push and open a PR" if project.remote else
          "; there is no remote, so the owner merges the branch in the project's folder"))
    print("    - afterwards: git -C %s worktree remove %s" % (quote(project.dir), quote(folder)))
    return 3 if plan.conflicts or failed else 0


def quote(text):
    return text if re.match(r"[\w@%+=:,./-]+$", text) else "'" + text.replace("'", "'\\''") + "'"


# --- New task IDs ------------------------------------------------------------------------

def read_map(path):
    """{old number: (new ID, new title or "")}"""
    found = OrderedDict()
    with open(path, encoding="utf-8") as f:
        for n, line in enumerate(f, 1):
            if not line.strip() or line.startswith("#"):
                continue
            cells = [c.strip() for c in line.rstrip("\r\n").split("\t")]
            if len(cells) not in (2, 3) or not re.match(r"T-\d+$", cells[0]) or not re.match(NEW_ID + "$", cells[1]):
                raise Stop("line %d of the map isn't an old ID, a tab, a new ID and optionally a tab and a title: %s" % (n, line.strip()))
            if "|" in "".join(cells):
                raise Stop("line %d of the map has a |, which would break the table" % n)
            if int(cells[0][2:]) in found:
                raise Stop("%s is in the map twice" % cells[0])
            found[int(cells[0][2:])] = (cells[1], cells[2] if len(cells) == 3 else "")
    new = [task for task, _ in found.values()]
    for task in new:
        if new.count(task) > 1:
            raise Stop("two tasks would become %s" % task)
    return found


def rename_rows(lines, names):
    """Renames the rows of every table in the tracker, in place. Returns [(number, title before, title after)]."""
    found, prev, table, fence, comment = [], None, None, False, False
    for i, line in enumerate(lines):
        if re.match(r"[ \t]*```", line):
            fence, prev, table = not fence, None, None
        elif fence:
            pass
        elif comment:
            comment = "-->" not in line
        elif "<!--" in line and "-->" not in line:
            comment, prev, table = True, None, None
        elif not line.lstrip().startswith("|"):
            prev = table = None
        elif table is None and prev is not None and re.match(r"[-:| \t]+$", line) and "-" in line:
            table = [plain(c).lower() for c in split_row(lines[prev])]
        elif table is None:
            prev = i
        else:
            cells, at = split_row(line), table.index("id") if "id" in table else 0
            m = re.match(r"T-(\d+)(?![A-Za-z0-9])", plain(cells[at])) if len(cells) > at else None
            if not m or int(m.group(1)) not in names:
                continue
            number = int(m.group(1))
            if number in [n for n, _, _ in found]:
                raise Stop("%s is in the tracker twice: fix that first" % m.group(0))
            new, title = names[number]
            cells[at] = "%s (was %s)" % (new, m.group(0))
            item = next((table.index(c) for c in ("item", "task", "title", "idea") if c in table), None)
            old = cells[item] if item is not None and item < len(cells) else ""
            if title and old and plain(old) != title:
                # The old title may say more than the new one, so it goes into the notes.
                notes = next((k for k, c in enumerate(table) if c == "notes"), None)
                if notes is None:
                    notes = next((k for k, c in enumerate(table) if re.search(r"\b(pr|sha|link)\b", c)), None)
                if notes is None:
                    raise Stop("%s: no Notes column to keep the old title in; leave its new title out of the map" % m.group(0))
                cells += [""] * (notes + 1 - len(cells))
                if not cells[notes]:
                    cells[notes] = old
                elif table[notes] == "notes":
                    cells[notes] = "%s. %s" % (old.rstrip("."), cells[notes])
                else:
                    cells[notes] = "%s · %s" % (cells[notes], old)
                cells[item] = title
            lines[i] = join_row(cells)
            found.append((number, plain(old), title or plain(old)))
    return found


def area_codes(lines):
    """The codes in the tracker's Areas table."""
    for i, line in enumerate(lines[:-1]):
        if line.lstrip().startswith("|") and plain(split_row(line)[0]).lower() == "code" and re.match(r"[-:| \t]+$", lines[i + 1]):
            rows = []
            for row in lines[i + 2:]:
                if not row.lstrip().startswith("|"):
                    break
                rows.append(plain(split_row(row)[0]))
            return rows
    return []


def cmd_rename(kit, args):
    if len(args.dirs) != 1 or args.all or not args.map:
        raise Stop("rename takes one project folder and --map FILE")
    root, names = os.path.abspath(args.dirs[0]), read_map(args.map)
    # Tracked and new files, not ignored ones. Symlinks are left alone.
    listed = git(root, "ls-files", "-z", "-co", "--exclude-standard", "--", "*.md").stdout.decode("utf-8", "surrogateescape").split("\0")
    files = sorted(set(f for f in listed if f and os.path.isfile(os.path.join(root, f)) and not os.path.islink(os.path.join(root, f))))
    if TRACKER not in files:
        raise Stop("no %s in %s" % (TRACKER, root))
    texts = {f: read(os.path.join(root, f)).decode("utf-8", "surrogateescape") for f in files}

    # The tracker's rows. They stay in their order: that is the ranking the owner agreed.
    before = texts[TRACKER]
    eol = "\r\n" if "\r\n" in before else "\n"
    lines = before.replace("\r\n", "\n").split("\n")
    code, areas = re.search(CODE_LINE, before), area_codes(lines)
    if not code or not areas:
        raise Stop("the tracker needs its project code and Areas table first (docs/process/naming.md)")
    taken = set(re.findall(r"(?m)^[ \t]*\|[ *]*(%s)" % NEW_ID, before))
    for new, _ in names.values():
        if new in taken:
            raise Stop("%s is already in the tracker" % new)
        if new.split("-")[0] != code.group(1):
            raise Stop("%s doesn't start with the tracker's project code, %s" % (new, code.group(1)))
        if new.split("-")[1] not in areas:
            raise Stop("%s: add the area %s to the tracker's Areas table first" % (new, new.split("-")[1]))
    rows = rename_rows(lines, names)
    missing = sorted(set(names) - set(n for n, _, _ in rows))
    if missing:
        raise Stop("not in a table of the tracker: " + ", ".join("T-%03d" % n for n in missing))
    texts[TRACKER] = eol.join(lines)

    # Notes and plans of open tasks move with them. Archived ones keep their names.
    moves = {}
    for f in files:
        folder, name = posixpath.split(f)
        m = re.match(r"T-(\d+)((?:-.*)?\.md)$", name)
        if folder in ("docs/tasks", "docs/phases") and m and int(m.group(1)) in names:
            moves[f] = "%s/%s%s" % (folder, names[int(m.group(1))][0], m.group(2))
            if os.path.lexists(os.path.join(root, moves[f])) or list(moves.values()).count(moves[f]) > 1:
                raise Stop("%s already exists" % moves[f])

    def swap(text):
        # Not in branch names, paths and URLs (feat/T-012-x), nor where the old number is the point.
        return re.sub(r"(?<![\w.-])(?<![A-Za-z_./-]/)(?<!\(was )T-(\d+)(?![\w-]|\.md)",
                      lambda m: names[int(m.group(1))][0] if int(m.group(1)) in names else m.group(0), text)

    def links(text, f):
        def fix(m):
            path, tail = re.match(r"([^#?]*)(.*)", m.group(2)).groups()
            goal = posixpath.normpath(posixpath.join(posixpath.dirname(f), path)) if path else ""
            return m.group(1) + (posixpath.relpath(moves[goal], posixpath.dirname(f) or ".") + tail if goal in moves else m.group(2))
        text = re.sub(r"(\]\()([^() \t\r\n]+)", fix, text)
        text = re.sub(r"(?m)^(\[[^\]\n]+\]:[ \t]*)(\S+)", fix, text)
        for old, new in moves.items():   # paths in plain text, such as `docs/tasks/T-012.md`
            text = re.sub(r"(?<![\w./-])%s(?![\w-])" % re.escape(old), lambda m, new=new: new, text)
        return text

    # Numbers change only where the current state is written. Decisions, archived notes and lessons
    # say what was true then; "(was T-012)" in the tracker explains their numbers.
    original, changed = dict(texts, **{TRACKER: before}), []
    for f in files:
        after = links(texts[f], f)
        if f in (TRACKER, HANDOFF, "PROJECT_STATUS.md", "docs/roadmap.md") or f.startswith(("docs/tasks/", "docs/phases/")):
            after = swap(after)
        if after != original[f] or f in moves:
            changed.append((f, moves.get(f, f), after))

    for number, old, title in rows:
        print("  T-%03d -> %-14s %s" % (number, names[number][0], title) + ("" if old == title else "   (was: %s)" % old))
    left = sorted(set(re.findall(r"(?m)^[ \t]*\|[ *]*(T-\d+)", texts[TRACKER])))
    if left:
        print("  not in the map, so unchanged: " + ", ".join(left))
    print("  files:")
    for f, new, after in changed:
        pairs = zip(original[f].split("\n"), after.split("\n"))
        print("    %s: %d line(s)" % (f if f == new else "%s -> %s" % (f, new), sum(1 for a, b in pairs if a != b)))
    if not args.write:
        print("\nPreview only, nothing was changed. Run it again with --write to do it.")
        return 0
    for f, new, after in changed:
        if f != new and git(root, "mv", "--", f, new, check=False).returncode:
            os.rename(os.path.join(root, f), os.path.join(root, new))
        write(root, new, after.encode("utf-8", "surrogateescape"))
    print("\n%d task(s) renamed, nothing committed. Read `git diff HEAD`, then run scripts/check-context.sh." % len(rows))
    return 0



def cmd_snapshot(kit, args):
    """history/<version>/ holds the template files that changed in that version."""
    before = {}
    for v in kit.versions:
        if vkey(v) < vkey(kit.version):
            before.update(kit.changed[v])
    due = {p: d for p, d in kit.template.items() if before.get(p) != d}
    have = kit.changed.get(kit.version, {})
    gone = sorted(set(before) - set(kit.template))
    if gone:
        raise Stop("removing files from the template isn't supported yet: " + ", ".join(gone))
    if args.check:
        if due == have:
            return 0
        print("snapshot: the template differs from history/ in: %s\n  Raise the version in .claude-plugin/plugin.json if %s is released, "
              "then run: python3 skills/update-project/update.py snapshot"
              % (", ".join(sorted(p for p in set(due) | set(have) if due.get(p) != have.get(p))), kit.version))
        return 1
    root = os.path.join(HISTORY, kit.version)
    for path in set(have) - set(due):
        os.remove(os.path.join(root, *("gitignore" if path == ".gitignore" else path).split("/")))
    for path, data in due.items():
        full = os.path.join(root, *("gitignore" if path == ".gitignore" else path).split("/"))
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "wb") as f:
            f.write(data)
    print("snapshot: %s changes %d file(s)" % (kit.version, len(due)))
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=("plan", "apply", "rename", "snapshot"))
    parser.add_argument("dirs", nargs="*")
    parser.add_argument("--all", action="store_true")
    parser.add_argument("--status", action="append", default=[])
    parser.add_argument("--base")
    parser.add_argument("--from", dest="from_version")
    parser.add_argument("--name")
    parser.add_argument("--code")
    parser.add_argument("--map")
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--worktree")
    parser.add_argument("--no-fetch", action="store_true")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    args.statuses = {}
    for pair in args.status:
        old, _, new = pair.rpartition("=")
        if not old or new.strip().lower() not in STATUSES:
            parser.error("--status takes OLD=NEW, where NEW is one of: " + ", ".join(STATUSES))
        args.statuses[old.strip().lower()] = new.strip().lower()
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(errors="backslashreplace")   # names and statuses can hold anything
    try:
        return {"plan": cmd_plan, "apply": cmd_apply, "rename": cmd_rename, "snapshot": cmd_snapshot}[args.command](Kit(), args)
    except Stop as e:
        print("update: %s" % e, file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
