// The project map's network and layouts (dashboard/site/graph.js). Run: node --test tests/map.test.cjs
const test = require("node:test"), assert = require("node:assert/strict");
const G = require("../dashboard/site/graph.js");

const task = (id, needs = [], more = {}) => ({id, title: id, done: false, area: "", type: "feat", was: [], needs, decisions: [], state: "ready", pri: "P2", ...more});
const project = (tasks, more = {}) => ({id: "p", name: "P", areas: {}, tasks, ...more});
const keys = list => list.map(n => n.id);
const finite = at => { for (const [k, p] of at) assert.ok(Number.isFinite(p.x) && Number.isFinite(p.y), `${k} has no place`); };

test("links tasks both ways, across projects, and ignores what it doesn't know", () => {
  const g = G.build([project([task("A-X-01"), task("A-X-02", ["A-X-01", "T-999"])]), {...project([task("B-X-01", ["A-X-02"])]), id: "q"}]);
  assert.deepEqual(keys(g.tasks.get("p/A-X-01").to), ["A-X-02"]);
  assert.deepEqual(keys(g.tasks.get("q/B-X-01").from), ["A-X-02"]);
  assert.equal(g.tasks.get("p/A-X-01").affects, 2);
});
test("the same ID in two projects links only inside its own", () => {
  const g = G.build([project([task("T-001"), task("T-002", ["T-001"])]), {...project([task("T-001")]), id: "q"}, {...project([task("T-003", ["T-001"])]), id: "r"}]);
  assert.equal(g.tasks.get("p/T-002").from[0].key, "p/T-001");
  assert.equal(g.tasks.get("r/T-003").from.length, 0);
});
test("a task waits for its open steps", () => {
  const g = G.build([project([task("A-X-05"), task("A-X-05.1"), task("A-X-05.2", [], {done: true})])]);
  assert.deepEqual(keys(g.tasks.get("p/A-X-05").from), ["A-X-05.1"]);
});
test("every view places every task, also with a circle in Needs", () => {
  const g = G.build([project([task("T-001", ["T-003"]), task("T-002", ["T-001"]), task("T-003", ["T-002"]), task("T-004", [], {done: true, date: "2026-01-01"})])]);
  for (const view of ["constellation", "tracks"]) for (const scope of ["", "p"]) {
    const out = G[view](g, scope, G.pick(g, scope)); finite(out.at); assert.equal(out.at.size, 4, view);
  }
  const r = G.ripple(g, "p/T-001"); finite(r.at); assert.equal(r.at.size, 3);
});
test("constellation keeps dots apart", () => {
  const g = G.build([project(Array.from({length: 120}, (_, i) => task("T-" + String(i).padStart(3, "0"))))]);
  const at = [...G.constellation(g, "p", G.pick(g, "p")).at.values()];
  for (let i = 0; i < at.length; i++) for (let j = 0; j < i; j++) assert.ok(Math.hypot(at[i].x - at[j].x, at[i].y - at[j].y) > 9);
});
test("tracks puts each open task right of what it needs, finished ones left of today", () => {
  const g = G.build([project([task("A-X-01"), task("A-Y-01", ["A-X-01"], {area: "Y"}), task("A-X-02", [], {done: true, area: "X"})], {areas: {X: "Ex", Y: "Why"}})]);
  const {at, labels} = G.tracks(g, "p", G.pick(g, "p"));
  assert.ok(at.get("p/A-Y-01").x > at.get("p/A-X-01").x && at.get("p/A-X-01").x > 0 && at.get("p/A-X-02").x < 0);
  assert.ok(labels.some(l => l.text === "Why"));
});
test("ripple: needs at the left, what waits at the right, far ones share the last ring", () => {
  const list = [task("T-000")]; for (let i = 1; i < 12; i++) list.push(task("T-" + String(i).padStart(3, "0"), ["T-" + String(i - 1).padStart(3, "0")]));
  const g = G.build([project(list)]), r = G.ripple(g, "p/T-002");
  assert.ok(r.at.get("p/T-001").x < 0 && r.at.get("p/T-003").x > 0);
  assert.equal(r.at.get("p/T-011").ring, 4); assert.equal(r.to, 9); assert.equal(r.from, 2);
  const wide = G.build([project([task("T-000"), task("T-001", ["T-000"]), ...Array.from({length: 30}, (_, i) => task("T-1" + String(i).padStart(2, "0"), ["T-001"]))])]), w = G.ripple(wide, "p/T-001");
  assert.ok(Math.abs(Math.hypot(w.at.get("p/T-000").x, w.at.get("p/T-000").y) - w.lines.find(l => l.kind === "ring").r) < 1e-6);
  assert.equal(G.ripple(g, "p/none").at.size, 0);
});
test("needs you: the owner's tasks, most pressing first", () => {
  const g = G.build([project([task("T-001", [], {who: "owner", pri: "P2"}), task("T-002", [], {state: "waiting-owner", pri: "P1"}), task("T-003", [], {who: "assistant"}), task("T-004", [], {who: "owner", state: "blocked"})])]);
  assert.deepEqual(keys(G.needsYou(g, "")), ["T-002", "T-001"]);
});

const commits = Array.from({length: 40}, (_, i) => ({sha: "c" + i, date: `2026-01-${String(1 + Math.floor(i / 2)).padStart(2, "0")}T10:00:00Z`, text: "commit " + i}));
const branch = (name, from, into, more = {}) => ({name, title: name, pr: null, from, into, commits: [{sha: "x", date: commits[0].date, text: "x"}], count: 1, tasks: [], ...more});
test("spine: a branch leaves main where it started, comes back where it merged, and knows its task", () => {
  const g = G.build([project([task("T-001")], {history: {main: "main", older: 0, commits, branches: [branch("a", 3, 5, {pr: 7, tasks: ["T-001"]}), branch("b", 4, 20), branch("open", 30, null)]}})]);
  const s = G.spine(g, "p"), y = s.at.get("p/@c0").y, x = k => s.at.get(k).x; finite(s.at);
  assert.equal(x("p/@c39"), 0); assert.ok(x("p/@c0") < x("p/@c1"));
  assert.ok(x("p/~#7") > x("p/@c3") && x("p/~#7") < x("p/@c5") && s.at.get("p/~#7").y !== y);
  assert.ok(x("p/~open") > 0);
  const d = s.branches.find(b => b.item.name === "a").d;
  assert.ok(d.startsWith(`M${x("p/@c3")} ${y}`) && d.endsWith(`${x("p/@c5")} ${y}`));
  assert.equal(g.tasks.get("p/T-001").branches[0].name, "a"); assert.equal(g.git.get("p/@c5").brought.name, "a");
  assert.equal(G.spine(g, "p", false).branches.length, 1);
});
test("spine: branches never share a place, also with the same name or an old start", () => {
  const many = Array.from({length: 18}, (_, i) => branch("same", i % 3 ? i : -1, i + 2));
  const g = G.build([project([], {tasks: [], history: {main: "main", older: 9, commits, branches: many}})]);
  const s = G.spine(g, "p"); finite(s.at); assert.equal(s.branches.length, 18);
  const spots = new Set([...s.at.values()].map(p => p.x + "," + p.y)); assert.equal(spots.size, s.at.size);
});
test("a project with Git but no tasks can still be opened", () => {
  const g = G.build([{id: "g", name: "G", history: {main: "main", older: 0, commits, branches: []}}]);
  assert.deepEqual(g.projects.map(p => p.id), ["g"]);
  for (const view of ["constellation", "tracks"]) assert.equal(G[view](g, "g", G.pick(g, "g")).at.size, 0);
  assert.equal(G.spine(g, "g").at.size, 40);
});
test("spine: all projects shows the newest commits only, and a project without Git is left out", () => {
  const g = G.build([project([task("T-001")], {history: {main: "main", older: 0, commits, branches: [branch("old", 1, 3), branch("long", 1, 39)]}}), {...project([task("T-001")]), id: "q"}]);
  const s = G.spine(g, ""); finite(s.at);
  assert.equal([...s.at.keys()].filter(k => k.includes("@")).length, 30);
  assert.deepEqual(s.branches.map(b => b.item.name), ["long"]);
});
