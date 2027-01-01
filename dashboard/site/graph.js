// The project map's network and layouts: what needs what, what one task affects, its Git
// history, and where each dot goes. No page access, so tests/map.test.cjs can run it.
(function (root) {
"use strict";

// Every task of every project, linked both ways. Keys are "<project id>/<task id>".
function build(projects) {
  const tasks = new Map(), list = [], byId = new Map();
  for (const p of projects) {
    const own = p.tasks || [];
    if (!own.length && !(p.history && p.history.commits.length)) continue;
    const named = Object.keys(p.areas || {}).length > 0 && own.some(t => t.area);
    const lanes = new Map(named ? Object.entries(p.areas) : []);
    for (const t of own) {
      // Without areas a project's lines are its kinds of work.
      const lane = named ? t.area || "–" : t.type || "other";
      if (!lanes.has(lane)) lanes.set(lane, named ? (lane === "–" ? "No area yet" : lane) : lane);
      const n = {...t, key: p.id + "/" + t.id, project: p.id, projectName: p.name, lane, from: [], to: []};
      tasks.set(n.key, n);
      byId.set(t.id, byId.has(t.id) ? null : n);   // null: the same ID in two projects
    }
    const used = new Set(own.map(t => tasks.get(p.id + "/" + t.id).lane));
    list.push({id: p.id, name: p.name, named, lanes: [...lanes].filter(([c]) => used.has(c)).map(([code, name]) => ({code, name}))});
  }
  const link = (need, task) => {
    if (need !== task && !task.from.includes(need)) { task.from.push(need); need.to.push(task); }
  };
  for (const n of tasks.values()) {
    for (const id of n.needs || []) {
      const other = tasks.get(n.project + "/" + id) || byId.get(id);
      if (other) link(other, n);
    }
    // A task waits for its open steps.
    const parent = /\.\d+[a-z]?$/.test(n.id) && tasks.get(n.key.replace(/\.\d+[a-z]?$/, ""));
    if (parent && !n.done && !parent.done) link(n, parent);
  }
  const graph = {tasks, projects: list, ...histories(projects, tasks)};
  for (const n of tasks.values()) n.affects = n.done ? 0 : reach(n, "to").size - 1;
  return graph;
}

// Commits of main and branches, as items with a key like tasks have. git: Map(key -> item).
function histories(projects, tasks) {
  const git = new Map(), all = [];
  for (const p of projects) {
    const h = p.history;
    if (!h || !h.commits || !h.commits.length) continue;
    const base = {project: p.id, projectName: p.name, was: [], from: [], to: [], affects: 0, tasks: []};
    const add = item => { git.set(item.key, item); return item; };
    const commits = h.commits.map((c, index) => add({...base, ...c, key: p.id + "/@" + c.sha, kind: "commit", id: c.sha, title: c.text, done: true, index}));
    const branches = (h.branches || []).map((b, i) => {
      let key = p.id + "/~" + (b.pr ? "#" + b.pr : b.name || i);
      if (git.has(key)) key += "~" + i;   // the same name merged twice
      const item = add({...base, ...b, from: [], left: b.from, key, kind: "branch", id: b.pr ? "#" + b.pr : "", title: b.title || b.name,
        open: b.into === null, done: b.into !== null, tasks: b.tasks.map(t => tasks.get(p.id + "/" + t)).filter(Boolean)});
      if (!item.open) commits[b.into].brought = item;
      for (const t of item.tasks) (t.branches = t.branches || []).push(item);
      return item;
    });
    all.push({project: p.id, projectName: p.name, main: h.main, older: h.older, commits, branches});
  }
  return {git, histories: all.sort((a, b) => a.commits.at(-1).date < b.commits.at(-1).date ? 1 : -1)};
}

// Open tasks reachable in one direction: Map(task -> steps away). Includes the start.
function reach(start, way) {
  const seen = new Map([[start, 0]]);
  let ring = [start];
  for (let d = 1; ring.length; d++) {
    const next = [];
    for (const n of ring) for (const m of n[way]) if (!m.done && !seen.has(m)) { seen.set(m, d); next.push(m); }
    ring = next;
  }
  return seen;
}

const PRI = {P0: 0, P1: 1, P2: 2, P3: 3};
// The kit's own order first; then what can't start yet, by priority. Stable and the same every time.
function order(a, b) {
  return (a.rank ?? 1e6) - (b.rank ?? 1e6) || (PRI[a.pri] ?? 4) - (PRI[b.pri] ?? 4) || b.affects - a.affects || (a.id < b.id ? -1 : a.id > b.id ? 1 : 0);
}
function pick(graph, scope) {
  return [...graph.tasks.values()].filter(n => !scope || n.project === scope);
}

// Open tasks with everything they need before them. A circle in Needs is cut at its last link.
function sorted(tasks) {
  const inside = new Set(tasks.filter(n => !n.done)), state = new Map(), out = [];
  const visit = n => {
    state.set(n, 1);
    for (const m of [...n.from].sort(order)) if (inside.has(m) && !state.has(m)) visit(m);
    state.set(n, 2); out.push(n);
  };
  for (const n of [...inside].sort(order)) if (!state.has(n)) visit(n);
  return out;
}

const size = n => n.done ? 4.5 : 6 + Math.min(8, 2 * Math.sqrt(n.affects));
// A layout: at: Map(key -> {x, y}), labels: fixed texts, lines: fixed strokes, edges: [from, to].
const empty = () => ({at: new Map(), labels: [], lines: [], edges: []});
function edgesOf(tasks) {
  const inside = new Set(tasks), out = [];
  for (const n of tasks) for (const m of n.from) if (inside.has(m)) out.push([m, n]);
  return out;
}

// One project's dots around its own centre: areas pull their tasks together, links pull too.
function cluster(tasks, lanes, named) {
  const laneOf = n => named ? n.lane : "";
  const at = tasks.map(() => null), index = new Map(tasks.map((n, i) => [n, i]));
  const spread = 26 * Math.sqrt(tasks.length), centre = {}, count = {};
  lanes.forEach((l, i) => {
    const a = i / lanes.length * 2 * Math.PI - Math.PI / 2, r = lanes.length > 1 ? spread * 0.62 : 0;
    centre[l.code] = {x: r * Math.cos(a) * 1.25, y: r * Math.sin(a)}; count[l.code] = 0;
  });
  tasks.forEach((n, i) => {
    const c = centre[laneOf(n)], k = count[laneOf(n)]++, a = k * 2.39996, r = 15 * Math.sqrt(k + 0.5);
    at[i] = {x: c.x + r * Math.cos(a), y: c.y + r * Math.sin(a), r: size(n)};
  });
  const pairs = edgesOf(tasks).map(([a, b]) => [index.get(a), index.get(b)]);
  for (let step = 0; step < 160; step++) {
    const heat = 1 - step / 160;
    for (let i = 0; i < at.length; i++) {
      const a = at[i], c = centre[laneOf(tasks[i])];
      a.x += (c.x - a.x) * 0.03 * heat; a.y += (c.y - a.y) * 0.03 * heat;
      for (let j = i + 1; j < at.length; j++) {
        const b = at[j], want = a.r + b.r + 13; let dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy);
        if (d >= want) continue;
        if (d < 0.01) { dx = 1; dy = 0.3; d = 1; }
        const push = (want - d) / d * 0.5; a.x -= dx * push; a.y -= dy * push; b.x += dx * push; b.y += dy * push;
      }
    }
    for (const [i, j] of pairs) {
      const a = at[i], b = at[j], dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy) || 1;
      const pull = Math.max(0, d - 46) / d * 0.05 * heat; a.x += dx * pull; a.y += dy * pull; b.x -= dx * pull; b.y -= dy * pull;
    }
  }
  return at;
}
function constellation(graph, scope, tasks) {
  const out = empty(), placed = [];
  const groups = graph.projects.map(p => ({p, tasks: tasks.filter(n => n.project === p.id)})).filter(g => g.tasks.length)
    .sort((a, b) => b.tasks.length - a.tasks.length || (a.p.id < b.p.id ? -1 : 1));
  for (const g of groups) {
    // Without areas there is nothing to group by: kinds of work aren't places.
    const at = cluster(g.tasks, g.p.named ? g.p.lanes.filter(l => g.tasks.some(n => n.lane === l.code)) : [{code: ""}], g.p.named);
    const mx = (Math.min(...at.map(a => a.x)) + Math.max(...at.map(a => a.x))) / 2, my = (Math.min(...at.map(a => a.y)) + Math.max(...at.map(a => a.y))) / 2;
    const r = Math.max(60, ...at.map(a => Math.hypot(a.x - mx, a.y - my))) + 34;
    // The biggest in the middle, the others on a spiral around it, as close as they fit.
    let x = 0, y = 0;
    for (let k = 1; placed.some(o => Math.hypot(o.x - x, o.y - y) < o.r + r); k++) {
      const a = k * 0.35, d = 9 * k * 0.35; x = d * Math.cos(a) * 1.5; y = d * Math.sin(a);
    }
    placed.push({x, y, r});
    g.tasks.forEach((n, i) => out.at.set(n.key, {x: x + at[i].x - mx, y: y + at[i].y - my}));
    if (!scope) out.labels.push({x, y: y + Math.min(...at.map(a => a.y)) - my - 20, text: g.p.name, kind: "project", project: g.p.id});
    else if (g.p.named) for (const l of g.p.lanes) {
      const dots = g.tasks.filter(n => n.lane === l.code).map(n => out.at.get(n.key));
      if (dots.length) out.labels.push({x: dots.reduce((s, d) => s + d.x, 0) / dots.length, y: Math.min(...dots.map(d => d.y)) - 18, text: l.name, kind: "area", lane: l.code});
    }
  }
  out.edges = edgesOf(tasks);
  return out;
}

// A line per area (or per project when all are shown): finished stops left of today, then the open
// ones, each to the right of everything it needs.
function tracks(graph, scope, tasks) {
  const out = empty(), project = graph.projects.find(p => p.id === scope);
  const lanes = (project ? project.lanes.map(l => ({...l, has: n => n.lane === l.code}))
    : graph.projects.map(p => ({code: p.id, name: p.name, project: p.id, has: n => n.project === p.id})))
    .map(l => ({...l, tasks: tasks.filter(l.has)})).filter(l => l.tasks.length);
  const row = new Map(), col = new Map(), next = lanes.map(() => 0);
  lanes.forEach((l, i) => l.tasks.forEach(n => row.set(n, i)));
  for (const n of sorted(tasks)) {
    const i = row.get(n);
    const c = Math.max(next[i], ...n.from.filter(m => col.has(m)).map(m => col.get(m) + 1));
    col.set(n, c); next[i] = c + 1;
  }
  const GAP = 52, DONE = 17, ROW = 150, last = Math.max(0, ...next);
  let left = 0;
  lanes.forEach((l, i) => {
    const y = i * ROW, done = l.tasks.filter(n => n.done).sort((a, b) => (a.date || "") < (b.date || "") ? 1 : (a.date || "") > (b.date || "") ? -1 : a.id < b.id ? 1 : -1);
    done.forEach((n, k) => out.at.set(n.key, {x: -40 - k * DONE, y}));
    for (const n of l.tasks) if (!n.done) out.at.set(n.key, {x: 40 + col.get(n) * GAP, y});
    const from = done.length ? -40 - (done.length - 1) * DONE : 0, to = next[i] ? 40 + (next[i] - 1) * GAP : 0;
    left = Math.min(left, from);
    out.lines.push({x1: from, y1: y, x2: to, y2: y, kind: "track", lane: l.code, project: l.project});
  });
  lanes.forEach((l, i) => out.labels.push({x: left - 30, y: i * ROW, text: l.name, kind: "lane", lane: l.code, project: l.project}));
  out.lines.push({x1: 0, y1: -60, x2: 0, y2: (lanes.length - 1) * ROW + 40, kind: "today"});
  out.labels.push({x: 0, y: -68, text: "Today", kind: "note"});
  out.width = last * GAP;
  out.edges = edgesOf(tasks).filter(([a]) => !a.done);
  out.slant = true;
  return out;
}

// A project's Git history: main is the spine, the newest commit at the right. A branch leaves it
// where the work started and comes back where it was merged; an open one runs on past the end.
function spine(graph, scope, showMerged = true) {
  const out = empty(), LANE = 50, NAME = 168;
  out.branches = []; out.links = [];
  let top = 0;
  for (const h of graph.histories.filter(h => !scope || h.project === scope)) {
    const cut = scope ? 0 : Math.max(0, h.commits.length - 30), commits = h.commits.slice(cut);
    const shown = h.branches.filter((b, i, all) => b.open ? scope || all.slice(0, i).filter(o => o.open).length < 4 : showMerged && b.into >= cut);
    const joins = new Set(shown.filter(b => !b.open).map(b => b.into));
    // Merges get more room: that's where the branches and their names are.
    const x = new Array(h.commits.length).fill(0);
    for (let i = x.length - 2; i >= cut; i--) x[i] = x[i + 1] - (joins.has(i + 1) ? 58 : 24);
    const edge = x[cut] - 40, xOf = i => i < cut ? edge : x[i];
    // The shortest stay closest to main, so a long-running branch goes around them.
    const lanes = new Map(), span = shown.map(b => {
      const x1 = xOf(b.left), x2 = b.open ? 70 : x[b.into], mid = (x1 + x2) / 2;
      return {b, x1, x2, l: b.open ? x1 : Math.min(x1, mid - NAME / 2), r: b.open ? x2 + NAME + 20 : Math.max(x2, mid + NAME / 2)};
    }).sort((p, q) => (p.x2 - p.x1) - (q.x2 - q.x1) || q.x2 - p.x2 || (p.b.key < q.b.key ? -1 : 1));
    for (const s of span) {
      for (let k = 1; ; k++) {
        s.lane = k % 2 ? -(k + 1) / 2 : k / 2;
        const row = lanes.get(s.lane) || [];
        if (row.every(o => s.r < o.l || s.l > o.r)) { row.push(s); lanes.set(s.lane, row); break; }
      }
    }
    const up = Math.max(0, ...[...lanes.keys()].map(k => -k)), low = Math.max(0, ...lanes.keys());
    const y = top + up * LANE; top = y + low * LANE + 96;
    out.lines.push({x1: h.older || cut ? edge : x[cut], y1: y, x2: 0, y2: y, kind: "main", project: h.project});
    out.labels.push({x: edge - 14, y, text: scope ? h.main : h.projectName, kind: "lane", project: scope ? undefined : h.project});
    commits.forEach(c => out.at.set(c.key, {x: x[c.index], y}));
    let last = Infinity;
    for (let i = h.commits.length - 1; i >= cut; i--) {
      const day = h.commits[i].date.slice(0, 10), newDay = i === cut || h.commits[i - 1].date.slice(0, 10) !== day;
      if (newDay && last - x[i] > 84) { out.labels.push({x: x[i], y: y + low * LANE + 30, text: day, kind: "day"}); last = x[i]; }
    }
    for (const s of span) {
      const {b, x1, x2} = s, by = y + s.lane * LANE, e = Math.min((x2 - x1) * 0.48, 34);
      const back = b.open ? `L${x2} ${by}` : `L${x2 - e} ${by}C${x2 - e * 0.2} ${by} ${x2 - e * 0.5} ${y} ${x2} ${y}`;
      out.branches.push({item: b, d: `M${x1} ${y}C${x1 + e * 0.5} ${y} ${x1 + e * 0.2} ${by} ${x1 + e} ${by}${back}`});
      // Its commits as small dots, as many as fit; the branch itself is the dot with the name.
      const flat = x2 - x1 - 2 * e, n = Math.min(b.commits.length - 1, Math.floor(flat / 11));
      const end = b.open ? x2 : (x1 + x2) / 2 + (n > 0 ? Math.min(flat / 2, n * 5.5) : 0);
      out.at.set(b.key, {x: end, y: by, open: b.open, mid: b.open ? 0 : (x1 + x2) / 2 - end});
      for (let k = 1; k <= n; k++) out.links.push({item: b, x: end - k * 11, y: by});
    }
  }
  return out;
}

// One task in the middle: what it waits for on the left, what waits for it on the right.
function ripple(graph, key) {
  const FAR = 4;   // everything further away shares the last ring
  const out = empty(), centre = graph.tasks.get(key);
  if (!centre) return out;
  out.at.set(key, {x: 0, y: 0, big: true});
  const radii = [], tree = new Set(), sides = [];
  for (const [way, side] of [["to", 1], ["from", -1]]) {
    const rings = [];
    const steps = reach(centre, way), back = way === "to" ? "from" : "to";
    // One line to each task, from the nearest one before it. The other links show on hover.
    for (const [n, d] of steps) if (d) { const m = n[back].find(m => steps.get(m) === d - 1); tree.add(way === "to" ? m.key + ">" + n.key : n.key + ">" + m.key); }
    for (const [n, d] of steps) if (d && !out.at.has(n.key)) (rings[Math.min(d, FAR)] = rings[Math.min(d, FAR)] || []).push(n);
    // Marked as placed right away, so a circle doesn't put a task on both sides.
    for (const n of rings.flat()) if (n) out.at.set(n.key, null);
    sides.push([side, rings]);
    const total = rings.flat().filter(Boolean).length;
    out[way] = total;
    out.labels.push({x: side * 60, y: -70, text: way === "to" ? (total ? total + " waiting for it" : "Nothing waits for it") : (total ? "Waits for " + total : "Waits for nothing"), kind: side > 0 ? "right" : "left"});
  }
  // Both sides share their rings, so each ring fits the fuller side.
  for (let d = 1, r = 0; sides.some(([, rings]) => rings[d]); d++) {
    radii[d] = r = Math.max(r + 270, ...sides.map(([, rings]) => (rings[d] || []).length * 32 / 2.2));
    for (const [side, rings] of sides) (rings[d] || []).sort(order).forEach((n, i, ring) => {
      const a = ring.length === 1 ? 0 : (i / (ring.length - 1) - 0.5) * 2.2;
      out.at.set(n.key, {x: side * r * Math.cos(a), y: r * Math.sin(a), ring: d, side});
    });
  }
  radii.forEach((r, d) => {
    out.lines.push({r, kind: "ring"});
    out.labels.push({x: 0, y: -r, text: d === 1 ? "Next to it" : d < FAR ? `${d} steps` : `${FAR} steps or more`, kind: "ringname"});
  });
  out.edges = edgesOf([...out.at.keys()].map(k => graph.tasks.get(k))).map(([a, b]) => [a, b, !tree.has(a.key + ">" + b.key)]);
  return out;
}

// What needs the owner, most pressing first.
function needsYou(graph, scope) {
  const urgent = {now: 0, soon: 1};
  return pick(graph, scope).filter(n => !n.done && (n.state === "waiting-owner" || (n.state === "ready" && /^(owner|both)/.test(n.who || ""))))
    .sort((a, b) => (PRI[a.pri] ?? 4) - (PRI[b.pri] ?? 4) || (urgent[a.urgency] ?? 2) - (urgent[b.urgency] ?? 2) || b.affects - a.affects || (a.key < b.key ? -1 : 1));
}

const api = {build, reach, sorted, order, pick, size, constellation, tracks, spine, ripple, needsYou};
if (typeof module !== "undefined" && module.exports) module.exports = api; else root.PKGraph = api;
})(this);
