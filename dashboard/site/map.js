// The project map: draws what graph.js works out, and handles zoom, search and the side panel.
// Read-only. Uses esc(), inline() and plain() from index.html.
const PKMap = (() => {
"use strict";
const G = PKGraph, NS = "http://www.w3.org/2000/svg";
const LENSES = {
  constellation: ["Constellation", "Every task is a dot. A bigger dot holds up more work. Lines join tasks that wait for each other."],
  tracks: ["Tracks", "A line for each {lane}. Finished left of today, then the open tasks: each one comes after everything it needs."],
  spine: ["Spine", "The Git history. The thick line is main, newest at the right. Branches leave it where the work started and come back where it was merged."],
  ripple: ["Ripple", "One task in the middle. Left is what it waits for, right is what waits for it. Click another to move to it."],
};
let graph, data, el, svg, view, edgeLayer, lineLayer, nodeLayer, labelLayer;
let lens = "constellation", scope = "", picked = "", showDone = true, layout = null, colour = new Map();
let cam = {x: 0, y: 0, k: 1}, nodes = new Map(), edges = [], ready = false, drawn = "", touched = false;
const by = s => el.querySelector(s);
const make = (tag, attrs, parent) => { const e = document.createElementNS(NS, tag); for (const k in attrs) e.setAttribute(k, attrs[k]); if (parent) parent.append(e); return e; };
const store = (k, v) => { try { if (v === undefined) return localStorage.getItem(k); localStorage.setItem(k, v); } catch { return null; } };
const short = (s, n) => s.length > n ? s.slice(0, n - 1).trimEnd() + "…" : s;
const find1 = key => graph.tasks.get(key) || graph.git.get(key);
// "feat(web): Add search" reads better as "Add search" on a short label.
const bare = s => s.replace(/^[a-z]+(\([^)]*\))?!?:\s*/, "").replace(/^./, c => c.toUpperCase());
const busy = n => n.open || n.state === "claimed" || /^(in progress|review|owner-test)/.test(n.status || "");

function setup(d) {
  data = d; graph = G.build(d.projects); el = document.getElementById("map"); ready = true;
  showDone = store("pk-done") !== "no";
  el.innerHTML = `
    <svg role="group" aria-label="Map of tasks"><g><g></g><g></g><g></g><g></g></g></svg>
    <div class="glass lenses" role="group" aria-label="View">${Object.entries(LENSES).map(([k, v], i) => `<button data-lens="${k}" title="Key ${i + 1}">${v[0]}</button>`).join("")}</div>
    <p class="hint"></p>
    <section class="glass needs" aria-label="Needs you"></section>
    <div class="glass key" aria-hidden="true"></div>
    <div class="glass tools"><label><input type="checkbox" ${showDone ? "checked" : ""}> <span></span></label><button data-zoom="0.7" aria-label="Zoom out">−</button><button data-zoom="1.4" aria-label="Zoom in">+</button><button data-zoom="fit" title="Key F">Fit</button></div>
    <aside class="glass side" aria-label="Task" hidden></aside>
    <dialog class="find" aria-label="Search"><input type="search" placeholder="Search tasks, decisions and projects" aria-label="Search" role="combobox" aria-expanded="true" aria-controls="found" autocomplete="off"><ul id="found" role="listbox"></ul></dialog>`;
  svg = by("svg"); view = svg.firstChild; [lineLayer, edgeLayer, nodeLayer, labelLayer] = view.children;
  by(".needs").classList.toggle("shut", innerWidth <= 860);
  controls(); search();
}

function legend() {
  const all = lens === "spine" ? [["commit on main", "commit"], ["merged branch", "done branch"], ["open branch", "busy"]]
    : [["finished", "done"], ["can't start yet", ""], ["can start", "ready"], ["being worked on", "busy"], ["needs you", "you"]];
  by(".key").innerHTML = all.map(([t, c]) => `<span><svg viewBox="-9 -9 18 18"><g class="node ${c}"><circle class="ring" r="8"/><circle class="body" r="4.5"/><circle class="core" r="2.2"/></g></svg>${t}</span>`).join("");
  by(".tools label span").textContent = lens === "spine" ? "Merged" : "Finished";
}
function go(next) {
  const s = {lens, scope, picked, ...next};
  if (next.lens === "ripple" && !s.picked) s.picked = biggest(s.scope);
  const hash = `#/map/${s.lens}/${encodeURIComponent(s.scope || "all")}${s.picked ? "/" + encodeURIComponent(s.picked) : ""}`;
  if (location.hash === hash) show(s.lens, s.scope, s.picked); else location.hash = hash;
}
// Ripple needs a task to start from: the one that holds up the most.
function biggest(s) { const all = G.pick(graph, s).filter(n => !n.done).sort((a, b) => b.affects - a.affects || G.order(a, b)); return all.length ? all[0].key : ""; }

function show(l, s, p) {
  lens = LENSES[l] ? l : "constellation";
  scope = graph.projects.some(x => x.id === s) ? s : "";
  picked = graph.tasks.has(p) ? p : "";
  // A branch or commit lives in Spine. Elsewhere, show the task it was for.
  if (graph.git.has(p)) picked = lens === "spine" ? p : (graph.git.get(p).tasks[0] || {key: ""}).key;
  if (lens === "ripple" && !picked) picked = biggest(scope);
  document.getElementById("scope").value = scope;
  legend(); side(); you();   // before drawing: what's open decides the room there is
  const want = [lens, scope, showDone, lens === "ripple" ? picked : ""].join();
  if (want !== drawn) { drawn = want; draw(); }
  by(".lenses").querySelectorAll("button").forEach(b => b.setAttribute("aria-pressed", b.dataset.lens === lens));
  const project = graph.projects.find(x => x.id === scope);
  by(".hint").textContent = LENSES[lens][1].replace("{lane}", !project ? "project" : project.named ? "area" : "kind of work (this project has no areas yet)");
  if (!layout.at.size) by(".hint").textContent = "Nothing to show here yet.";
  mark(picked);
}

function draw() {
  const tasks = G.pick(graph, scope).filter(n => showDone || !n.done);
  layout = lens === "ripple" ? G.ripple(graph, picked) : lens === "spine" ? G.spine(graph, scope, showDone) : G[lens](graph, scope, tasks);
  colour = new Map();
  const project = graph.projects.find(x => x.id === scope);
  (project ? project.lanes : [...graph.projects].sort((a, b) => G.pick(graph, b.id).length - G.pick(graph, a.id).length)).forEach((x, i) => colour.set(project ? x.code : x.id, `var(--c${i % 10})`));
  lineLayer.replaceChildren(); edgeLayer.replaceChildren(); labelLayer.replaceChildren();
  for (const l of layout.lines) {
    const e = l.kind === "ring" ? make("circle", {r: l.r}, lineLayer) : make("line", {x1: l.x1, y1: l.y1, x2: l.x2, y2: l.y2}, lineLayer);
    e.setAttribute("class", `fixed ${l.kind}${l.first ? " first" : ""}`);
    if (l.kind === "track") e.style.stroke = colour.get(l.project || l.lane);
  }
  edges = layout.edges.map(([a, b, weak]) => {
    const p = layout.at.get(a.key), q = layout.at.get(b.key), dx = q.x - p.x, dy = q.y - p.y;
    let d = `M${p.x} ${p.y}L${q.x} ${q.y}`;
    if (lens === "tracks" && dy) d = `M${p.x} ${p.y}C${p.x + dx / 2} ${p.y} ${p.x + dx / 2} ${q.y} ${q.x} ${q.y}`;
    else if (!dy && Math.abs(dx) > 60 && lens !== "constellation") d = `M${p.x} ${p.y}Q${p.x + dx / 2} ${p.y + Math.min(60, Math.abs(dx) / 5)} ${q.x} ${q.y}`;
    return {a, b, e: make("path", {d, class: weak ? "edge weak" : "edge"}, edgeLayer)};
  });
  const paint = t => t.kind === "commit" ? "var(--muted)" : t.kind === "branch" && scope ? (t.tasks.length ? colour.get(t.tasks[0].lane) : "") || "var(--muted)" : colour.get(scope ? t.lane : t.project) || "var(--muted)";
  for (const {item, d} of layout.branches || []) { const e = make("path", {d, class: `limb${item.open ? " open" : ""}`}, edgeLayer); e.dataset.key = item.key; e.style.color = paint(item); }
  for (const {item, x, y} of layout.links || []) { const e = make("circle", {cx: x, cy: y, r: 2.6, class: "limb bead"}, edgeLayer); e.dataset.key = item.key; e.style.color = paint(item); }
  for (const [key, n] of nodes) if (!layout.at.has(key)) { n.e.remove(); nodes.delete(key); }
  for (const [key, at] of layout.at) {
    const t = find1(key); let n = nodes.get(key);
    if (!n) {
      const e = make("g", {tabindex: "0", role: "button"}, nodeLayer);
      e.dataset.key = key;
      n = {e, t, hit: make("circle", {class: "hit"}, e), ring: make("circle", {class: "ring"}, e), body: make("circle", {class: "body"}, e), core: make("circle", {class: "core"}, e), text: make("text", {}, e)};
      nodes.set(key, n);
      e.setAttribute("aria-label", [t.id, t.title, stateText(t)].filter(Boolean).join(", "));
      e.setAttribute("class", ["node", t.kind || "", t.tags ? "tagged" : "", t.done ? "done" : t.state === "ready" ? "ready" : "", busy(t) ? "busy" : "", owners(t) ? "you" : ""].join(" "));
    }
    n.at = at;
    const r = at.big ? Math.max(10, G.size(t)) : G.size(t);
    n.r = r; n.hit.setAttribute("r", Math.max(r + 4, 11)); n.ring.setAttribute("r", r + 4); n.body.setAttribute("r", r); n.core.setAttribute("r", r * 0.45);
    n.e.style.transform = `translate(${at.x}px,${at.y}px)`;
    n.e.style.color = paint(t);
  }
  for (const l of layout.labels) {
    const e = make("text", {x: l.x, y: l.y, class: `fixed-label ${l.kind}${l.kind === "lane" && l.project && !scope ? " link" : ""}`}, labelLayer);
    e.textContent = l.text; l.e = e;
    e.setAttribute("text-anchor", {lane: "end", left: "end", right: "start"}[l.kind] || "middle");
    if (l.kind === "lane") e.setAttribute("dominant-baseline", "middle");
    if (l.lane && l.kind === "area") e.style.color = colour.get(l.lane);
    if (l.project && !scope) { e.dataset.project = l.project; e.setAttribute("tabindex", "0"); e.setAttribute("role", "button"); }
  }
  touched = false; fit();
}

const owners = t => !t.done && (t.state === "waiting-owner" || (t.state === "ready" && /^(owner|both)/.test(t.who || "")));
function stateText(t) {
  if (t.kind === "commit") return t.date.slice(0, 10) + (t.tags ? " · " + t.tags.join(", ") : "");
  if (t.kind === "branch") return t.open ? (t.pr ? "open pull request" : "not merged") : "merged";
  if (t.done) return "finished" + (t.date ? " " + t.date : "");
  if (t.rank === 1) return "next in its project";
  if (t.state === "ready") return "can start" + (owners(t) ? ", needs you too" : "");
  return {"waiting-owner": "needs you", claimed: "being worked on", blocked: "can't start yet", "not-yet": "starts later", "other-machine": "needs another machine"}[t.state] || t.status || "open";
}

// --- Zoom -----------------------------------------------------------------------------------
function apply() {
  view.setAttribute("transform", `translate(${cam.x} ${cam.y}) scale(${cam.k})`);
  svg.style.setProperty("--k", cam.k);
  cancelAnimationFrame(apply.f); apply.f = requestAnimationFrame(names);
}
function fit() {
  const pts = [...layout.at.values()].map(p => [p.x, p.y]), box = svg.getBoundingClientRect();
  if (!box.width) return;
  if (!pts.length) { cam = {x: box.width / 2, y: box.height / 2, k: 1}; return apply(); }
  let x1 = Math.min(...pts.map(p => p[0])), x2 = Math.max(...pts.map(p => p[0])), y1 = Math.min(...pts.map(p => p[1])), y2 = Math.max(...pts.map(p => p[1]));
  // Room for the panels, and for the texts at the edges, which don't shrink with the zoom.
  const wide = innerWidth > 860, open = !by(".side").hidden;
  const pad = {l: wide ? (by(".needs").classList.contains("shut") ? 30 : 324) : 20, r: wide ? (open ? 400 : 40) : 20, t: {constellation: 125, tracks: 200, spine: 130}[lens] || 120, b: wide ? 76 : 130};
  const lane = Math.max(0, ...layout.labels.filter(l => l.kind === "lane").map(l => l.text.length * 7.6)); pad.l += lane ? lane + 26 : 0;
  if (lens === "ripple") { pad.l += wide ? 150 : 0; pad.r += wide ? 190 : 60; }
  if (lens === "tracks") pad.r += 70;
  if (lens === "spine") { y1 -= 24; y2 += 40; x2 = Math.max(x2, 0); pad.r += [...layout.at.values()].some(p => p.open) ? 190 : 30; }
  const w = Math.max(120, box.width - pad.l - pad.r), h = Math.max(120, box.height - pad.t - pad.b);
  let k = Math.min(1.6, w / Math.max(1, x2 - x1), h / Math.max(1, y2 - y1));
  // A wide drawing starts at a size that can be read, from its left side or from today.
  const least = lens === "tracks" ? 0.8 : lens === "spine" ? 0.9 : lens === "ripple" ? 0.6 : 0;
  let x = pad.l + (w - (x2 - x1) * k) / 2 - x1 * k, y = pad.t + (h - (y2 - y1) * k) / 2 - y1 * k;
  if (k < least) {
    k = least; x = pad.l - x1 * k; y = pad.t - y1 * k;
    if (lens === "tracks" && -x1 * k > w * 0.3) x = pad.l + w * 0.3;
    // The newest commits first, and a project's main line in the middle.
    if (lens === "spine") {
      x = pad.l + w - x2 * k; const fits = (y2 - y1) * k <= h;
      y = fits ? pad.t + (h - (y2 - y1) * k) / 2 - y1 * k : scope ? pad.t + h / 2 - layout.lines[0].y1 * k : pad.t - y1 * k;
    }
    if (lens === "ripple") { x = pad.l + Math.min(-x1 * k, w * 0.45); y = pad.t + h / 2; }
  }
  cam = {x, y, k}; apply();
}
function zoom(f, cx, cy) {
  const k = Math.min(5, Math.max(0.12, cam.k * f)); f = k / cam.k;
  cam = {x: cx - (cx - cam.x) * f, y: cy - (cy - cam.y) * f, k}; touched = true; apply();
}
function centre(key) {
  const n = nodes.get(key); if (!n) return;
  const box = svg.getBoundingClientRect(), x = n.at.x * cam.k + cam.x, y = n.at.y * cam.k + cam.y;
  const right = box.width - (innerWidth > 860 ? 400 : 20), low = innerWidth > 860 ? box.height - 60 : box.height * 0.36;
  const left = innerWidth > 860 && !by(".needs").classList.contains("shut") ? 320 : 20;
  if (x < left || x > right || y < 90 || y > low) { cam.x += (left + right) / 2 - x; cam.y += (90 + low) / 2 - y; apply(); }
}

// Names for as many dots as fit without covering each other, the most important first.
function names() {
  const near = svg.classList.contains("focus"), taken = [], box = svg.getBoundingClientRect(), edge = innerWidth > 860 && !by(".needs").classList.contains("shut") ? 318 : 14;
  const free = b => b[2] > 0 && b[0] < box.width && b[3] > 0 && b[1] < box.height && !taken.some(o => b[0] < o[2] && b[2] > o[0] && b[1] < o[3] && b[3] > o[1]);
  for (const l of layout.labels) {
    const w = l.text.length * (l.kind === "project" && innerWidth > 860 ? 9 : 7.6); let x = l.x * cam.k + cam.x;
    // A line keeps its name in sight when you move along it.
    if (l.kind === "lane") { x = Math.max(x, edge + w); l.e.setAttribute("x", (x - cam.x) / cam.k); }
    const y = l.y * cam.k + cam.y, a = {lane: 1, left: 1, right: 0}[l.kind] ?? 0.5;
    const b = [x - w * a, y - 14, x + w * (1 - a), y + 6], ok = !["area", "ringname", ...(innerWidth > 860 ? [] : ["project"])].includes(l.kind) || free(b);
    l.e.style.display = ok ? "" : "none"; if (ok) taken.push(b);
  }
  const all = [...nodes.values()], rank = n => (n.t.key === picked ? -4 : 0) + (n.at.big ? -2 : 0) + (n.t.done ? 3 : 0) + (owners(n.t) ? -0.5 : 0) + (n.t.kind === "branch" ? n.t.open ? -4 : -3 : 0) - Math.min(1, n.t.affects / 20);
  if (!layout.slant) for (const n of all) { const x = n.at.x * cam.k + cam.x, y = n.at.y * cam.k + cam.y, r = n.r * cam.k; taken.push([x - r, y - r, x + r, y + r]); }
  all.sort((a, b) => rank(a) - rank(b));
  const enough = cam.k > (lens === "constellation" ? (scope ? 0.85 : 1) : lens === "tracks" ? 0.5 : 0.35);
  for (const n of all) {
    const on = near ? n.e.classList.contains("near") : enough || n.t.key === picked;
    if (!on) { n.e.classList.remove("named"); continue; }
    const x = n.at.x * cam.k + cam.x, y = n.at.y * cam.k + cam.y, off = n.r * cam.k + 7, t = n.text; let b, text, set;
    if (lens === "tracks") {
      // Slanted like the stops of a metro map.
      if (n.t.done && cam.k < 1.3 && !near && n.t.key !== picked) { n.e.classList.remove("named"); continue; }
      text = short(n.t.title, 24); const w = text.length * 6;
      set = {x: 0, y: 0, "text-anchor": "start", transform: `translate(${4 / cam.k} ${-off / cam.k}) rotate(-34)`};
      b = [];   // small boxes along the slant
      for (let s = 8; s < w; s += 14) b.push([x + s * 0.83 - 3, y - off - s * 0.56 - 11, x + s * 0.83 + 9, y - off - s * 0.56]);
    } else if (lens === "spine") {
      // A branch has its name on its line; a commit of main only when you're close, or its version.
      const commit = n.t.kind === "commit", tag = commit && n.t.tags ? n.t.tags.at(-1) : "", close = n.t.key === picked || n.t.key === svg.over || cam.k > 2.6;
      if (commit && !tag && !close) { n.e.classList.remove("named"); continue; }
      text = commit && !close ? tag : short(commit ? n.t.title : bare(n.t.title), commit || n.t.key === picked || n.t.key === svg.over ? 60 : Math.max(12, Math.floor((n.at.open ? 30 : 26) * Math.max(1, cam.k))));
      const w = text.length * 6.1, mid = (n.at.mid || 0) * cam.k;
      set = n.at.open ? {x: off / cam.k, y: 4 / cam.k, "text-anchor": "start"} : {x: n.at.mid || 0, y: commit ? (off + 9) / cam.k : -off / cam.k, "text-anchor": "middle"};
      const x0 = n.at.open ? x + off : x + mid - w / 2, y0 = y + set.y * cam.k;
      b = [x0, y0 - 10, x0 + w, y0 + 3];
    } else {
      const leftward = n.at.side === -1; text = short(n.t.title, lens === "ripple" ? 34 : 30); const w = text.length * 6.3;
      set = lens === "ripple" && n.at.big ? {x: 0, y: (off + 12) / cam.k, "text-anchor": "middle"}
        : {x: (leftward ? -off : off) / cam.k, y: 4 / cam.k, "text-anchor": leftward ? "end" : "start"};
      const x0 = set["text-anchor"] === "middle" ? x - w / 2 : leftward ? x - off - w : x + off, y0 = y + set.y * cam.k;
      b = [x0, y0 - 11, x0 + w, y0 + 4];
    }
    const boxes = Array.isArray(b[0]) ? b : [b], ok = boxes.some(free) && boxes.every(o => free(o) || o[0] > box.width || o[1] < 0); n.e.classList.toggle("named", ok); if (!ok) continue;
    taken.push(...boxes); t.removeAttribute("transform"); for (const k in set) t.setAttribute(k, set[k]); t.textContent = text;
  }
}
// Lights up a task with everything it waits for and everything that waits for it.
function mark(key) {
  const t = find1(key), near = new Set();
  let on = t && nodes.has(key) && lens !== "ripple";
  if (lens === "spine" && t) {
    // A branch with the two commits it joins; for a task, all its branches.
    const h = graph.histories.find(h => h.project === t.project);
    for (const b of t.kind === "branch" ? [t] : t.kind === "commit" ? [t.brought].filter(Boolean) : t.branches || []) {
      near.add(b.key); for (const i of [b.left, b.into]) if (h.commits[i]) near.add(h.commits[i].key);
    }
    if (t.kind) near.add(t.key);
    for (const k of near) if (!nodes.has(k)) near.delete(k);
    on = [...near].some(k => graph.git.get(k).kind === "branch") || near.has(key);
    edgeLayer.querySelectorAll(".limb").forEach(e => e.classList.toggle("hot", near.has(e.dataset.key)));
  } else if (on) {
    for (const way of ["from", "to"]) for (const n of G.reach(t, way).keys()) near.add(n.key);
    for (const n of t.from) near.add(n.key);
  }
  svg.classList.toggle("focus", !!on);
  for (const [k, n] of nodes) { n.e.classList.toggle("near", near.has(k)); n.e.classList.toggle("picked", k === picked); }
  for (const e of edges) e.e.classList.toggle("hot", lens === "ripple" ? [e.a.key, e.b.key].includes(key) : near.has(e.a.key) && near.has(e.b.key));
  cancelAnimationFrame(apply.f); apply.f = requestAnimationFrame(names);
}

// --- Panels ---------------------------------------------------------------------------------
function you() {
  const list = G.needsYou(graph, scope), next = G.pick(graph, scope).filter(n => n.rank === 1).sort((a, b) => a.pri < b.pri ? -1 : a.pri > b.pri ? 1 : 0), shut = by(".needs").classList.contains("shut");
  const row = n => `<li><button data-key="${esc(n.key)}">${esc(n.title)}<small>${esc([scope ? "" : n.projectName, n.pri, n.affects ? `holds up ${n.affects}` : "", n.due ? "due " + n.due : ""].filter(Boolean).join(" · "))}</small></button></li>`;
  by(".needs").innerHTML = `<button aria-expanded="${!shut}"><span>Needs you <span class="n">${list.length}</span></span><span aria-hidden="true">${shut ? "▸" : "▾"}</span></button>
    <ul>${list.slice(0, 40).map(row).join("") || "<li><small style='padding:0 8px'>Nothing right now.</small></li>"}
    ${next.length ? `<h3>Next for the assistant</h3>${next.map(row).join("")}` : ""}</ul>`;
}
const prompts = t => [[`Copy “pick up ${t.id}”`, `pick up ${t.id}`], [`Copy “do ${t.id} next”`, `do ${t.id} next`]];
function side() {
  const t = find1(picked), box = by(".side"); box.hidden = !t; by(".hint").hidden = !!t && innerWidth <= 860; by(".tools").classList.toggle("shift", !!t); if (!t) return;
  box.setAttribute("aria-label", t.kind || "task");
  const p = data.projects.find(x => x.id === t.project), ctx = {id: p.id, docs: p.docs || [], repo: p.repo, dir: "docs"};
  const rows = list => `<div class="rows">${list.map(n => `<button data-key="${esc(n.key)}"><span class="dot ${n.done ? "done" : ""}"></span><span>${esc(n.title)} <small>${esc([n.id, stateText(n)].filter(Boolean).join(" · "))}</small></span></button>`).join("")}</div>`;
  const part = (name, html) => html ? `<h3>${name}</h3>${html}` : "";
  if (t.kind) { box.innerHTML = gitSide(t, p, rows, part); box.scrollTop = 0; return; }
  const lane = graph.projects.find(x => x.id === t.project).lanes.find(l => l.code === t.lane);
  const decisions = (t.decisions || []).map(d => { const r = (p.decisions || []).find(x => plain(x.ID) === d); return `<p><strong>${esc(d)}</strong>${r ? " " + inline(r.Decision || "", ctx) + (r.Status ? ` <small>${esc(plain(r.Status))}</small>` : "") : ""}</p>`; }).join("");
  const loose = !t.done && t.needsText && !t.from.length && !(t.decisions || []).length ? `<p>${inline(t.needsText, ctx)}</p>` : "";
  box.innerHTML = `<button class="close" aria-label="Close">✕</button>
    <div class="id">${esc(t.id)}${t.was.length ? ` (was ${esc(t.was.join(", "))})` : ""}</div><h2>${esc(t.title)}</h2>
    <p>${esc(t.projectName)} · ${esc(lane ? lane.name : t.lane)}</p>
    <p><strong>${esc(stateText(t).replace(/^./, c => c.toUpperCase()))}</strong>${t.pri ? ` · ${esc(t.pri)}` : ""}${t.urgency && t.urgency !== "whenever" ? ` · ${esc(t.urgency)}` : ""}${t.due ? ` · due ${esc(t.due)}` : ""}</p>
    ${!t.done && t.state !== "ready" && t.why ? `<p class="id">${esc(t.why)}</p>` : ""}
    ${t.done ? "" : prompts(t).map(([label, text], i) => `<button class="act ${i ? "" : "main"}" data-copy="${esc(text)}">${esc(label)}</button>`).join("")}
    ${t.done || lens === "ripple" ? "" : `<button class="act" data-ripple="${esc(t.key)}">Show its ripple</button>`}
    ${part(`Waits for (${t.from.length})`, t.from.length ? rows(t.from) : loose)}
    ${part(`Waiting for it (${t.to.length}${t.affects > t.to.length ? `, ${t.affects} in all` : ""})`, t.to.length ? rows(t.to) : "")}
    ${part("Branches", t.branches ? rows(t.branches) : "")}
    ${part("Decisions", decisions)}
    ${part("Notes", t.notes ? `<p>${inline(t.notes, ctx)}</p>` : "")}
    ${part("Links", [t.ref ? `<p>${inline(t.ref, ctx)}</p>` : "", t.note ? `<p><a href="#/p/${encodeURIComponent(p.id)}/docs/${encodeURIComponent(t.note)}">Task note</a></p>` : "", `<p><a href="#/p/${encodeURIComponent(p.id)}/tracker">${esc(p.name)}'s tracker</a></p>`].join(""))}`;
  box.scrollTop = 0;
}

function gitSide(t, p, rows, part) {
  const day = d => new Date(d).toLocaleString(undefined, {dateStyle: "medium", timeStyle: "short"}), web = /^https:\/\/github\.com\//.test(p.repo) ? p.repo.replace(/\/+$|\.git$/g, "") : "";
  const link = (path, text) => web ? `<p><a href="${esc(web + path)}" target="_blank" rel="noopener">${esc(text)}</a></p>` : "";
  const commits = graph.histories.find(h => h.project === t.project).commits, top = `<button class="close" aria-label="Close">✕</button>`;
  if (t.kind === "commit") return `${top}<div class="id">${esc(t.sha)} on main</div><h2>${esc(t.title)}</h2><p>${esc(t.projectName)} · ${esc(day(t.date))}</p>
    ${part("Version", t.tags ? `<p>${esc(t.tags.join(", "))}</p>` : "")}${part("Brought in by", t.brought ? rows([t.brought]) : "")}${part("Links", link("/commit/" + t.sha, "This commit on GitHub"))}`;
  const from = commits[t.left], into = commits[t.into], more = t.count - t.commits.length;
  return `${top}<div class="id">${esc([t.id, t.name].filter(Boolean).join(" · "))}</div><h2>${esc(t.title)}</h2>
    <p>${esc(t.projectName)} · <strong>${esc(stateText(t).replace(/^./, c => c.toUpperCase()))}</strong>${into ? " " + esc(day(into.date)) : ""}</p>
    ${part(t.tasks.length > 1 ? "Tasks" : "Task", t.tasks.length ? rows(t.tasks) : "")}
    ${part("Left main after", from ? rows([from]) : "<p>An older commit, not on this map.</p>")}
    ${part(`Commits${t.count ? ` (${t.count})` : ""}`, t.commits.length ? (more > 0 ? `<p><small>The last ${t.commits.length}.</small></p>` : "") + `<ol class="log">${t.commits.map(c => `<li>${esc(c.text)}<small>${esc(c.sha)} · ${esc(day(c.date))}</small></li>`).join("")}</ol>` : "<p>Squashed into one commit, so Git no longer has them.</p>")}
    ${part("Came back as", into ? rows([into]) : "")}
    ${part("Links", t.pr ? link("/pull/" + t.pr, `Pull request #${t.pr} on GitHub`) : "")}`;
}

function controls() {
  const hover = e => { const n = e.target.closest && e.target.closest("[data-key]"); return n && n.dataset.key; };
  el.addEventListener("click", e => {
    const b = e.target.closest("button"); if (!b) return;
    if (b.dataset.lens) go({lens: b.dataset.lens});
    else if (b.dataset.zoom === "fit") fit();
    else if (b.dataset.zoom) { const r = svg.getBoundingClientRect(); zoom(+b.dataset.zoom, r.width / 2, r.height / 2); }
    else if (b.dataset.key) choose(b.dataset.key);
    else if (b.dataset.ripple) go({lens: "ripple", picked: b.dataset.ripple});
    else if (b.dataset.copy) copy(b);
    else if (b.classList.contains("close")) close();
    else if (b.parentElement.classList.contains("needs")) { b.parentElement.classList.toggle("shut"); you(); by(".needs>button").focus(); }
  });
  by(".tools input").addEventListener("change", e => { showDone = e.target.checked; store("pk-done", showDone ? "yes" : "no"); show(lens, scope, picked); });

  // One pointer drags, two pinch. A press that doesn't move is a click.
  const down = new Map(); let moved = 0, start = null, pinched = false;
  svg.addEventListener("pointerdown", e => { if (e.button) return; if (!down.size) { moved = 0; pinched = false; start = e.target; } down.set(e.pointerId, [e.clientX, e.clientY]); });
  svg.addEventListener("pointermove", e => {
    const was = down.get(e.pointerId);
    if (!was) { if (e.pointerType === "mouse") { const k = hover(e); if (k !== svg.over) { svg.over = k; mark(k || picked); } } return; }
    const now = [e.clientX, e.clientY];
    if (down.size === 1) {
      moved += Math.hypot(now[0] - was[0], now[1] - was[1]);
      if (moved > 5) { if (!svg.hasPointerCapture(e.pointerId)) svg.setPointerCapture(e.pointerId); svg.classList.add("moving"); cam.x += now[0] - was[0]; cam.y += now[1] - was[1]; touched = true; apply(); }
    } else if (down.size === 2) {
      pinched = true;
      const other = [...down].find(([id]) => id !== e.pointerId)[1], d0 = Math.hypot(was[0] - other[0], was[1] - other[1]), d1 = Math.hypot(now[0] - other[0], now[1] - other[1]), r = svg.getBoundingClientRect();
      if (d0) zoom(d1 / d0, (now[0] + other[0]) / 2 - r.left, (now[1] + other[1]) / 2 - r.top);
    }
    down.set(e.pointerId, now);
  });
  const up = e => {
    if (!down.delete(e.pointerId)) return; svg.classList.remove("moving");
    if (down.size || moved > 5 || pinched || e.type !== "pointerup") return;
    const n = start.closest("[data-key]"), l = start.closest("[data-project]");
    if (n) choose(n.dataset.key); else if (l) go({scope: l.dataset.project, picked: ""}); else if (picked && lens !== "ripple") close();
  };
  svg.addEventListener("pointerup", up); svg.addEventListener("pointercancel", up);
  svg.addEventListener("pointerleave", () => { if (svg.over) { svg.over = ""; mark(picked); } });
  svg.addEventListener("wheel", e => { e.preventDefault(); const r = svg.getBoundingClientRect(); zoom(Math.exp(-e.deltaY * (e.deltaMode ? 0.05 : 0.0016)), e.clientX - r.left, e.clientY - r.top); }, {passive: false});
  svg.addEventListener("focusin", e => { const k = e.target.matches(":focus-visible") && hover(e); if (k) { mark(k); centre(k); } });
  svg.addEventListener("keydown", e => {
    if (e.key !== "Enter" && e.key !== " ") return;
    const k = hover(e), l = e.target.closest("[data-project]"); e.preventDefault();
    if (k) choose(k); else if (l) go({scope: l.dataset.project, picked: ""});
  });
  addEventListener("keydown", e => {
    if (el.hidden) return;
    if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k") { e.preventDefault(); return openSearch(); }
    if (e.ctrlKey || e.metaKey || e.altKey || by(".find").open || /^(INPUT|SELECT|TEXTAREA)$/.test(e.target.tagName)) return;
    const l = Object.keys(LENSES)[e.key - 1];
    if (l) go({lens: l}); else if (e.key === "/") { e.preventDefault(); openSearch(); } else if (e.key === "f") fit(); else if (e.key === "Escape" && picked) close();
  });
  new ResizeObserver(() => { if (layout && !el.hidden) touched ? apply() : fit(); }).observe(svg);
}
function choose(key) {
  const t = find1(key); if (!t) return;
  // Show it where it can be seen: its own project, a view that has it, finished ones on.
  if (t.done && t.kind !== "commit" && !showDone) { showDone = true; by(".tools input").checked = true; }
  const wide = scope && scope !== t.project ? t.project : scope;
  const has = t.kind ? false : lens === "ripple" ? !t.done : lens !== "spine" || t.branches;
  // All projects show only the newest commits, one project shows more.
  if (t.kind) return go({picked: key, scope: lens === "spine" && nodes.has(key) ? scope : t.project, lens: "spine"}), requestAnimationFrame(() => centre(key));
  go({picked: key, scope: wide, lens: has ? lens : "constellation"});
  requestAnimationFrame(() => centre(lens === "spine" && t.branches ? t.branches.at(-1).key : key));
}
function close() { lens === "ripple" ? go({lens: "constellation", picked: ""}) : go({picked: ""}); }
async function copy(b) {
  const label = b.dataset.label || (b.dataset.label = b.textContent);
  try { await navigator.clipboard.writeText(b.dataset.copy); b.textContent = "Copied"; }
  catch { b.textContent = b.dataset.copy; getSelection().selectAllChildren(b); return; }   // no clipboard: select it instead
  setTimeout(() => { b.textContent = label; }, 1500);
}

// --- Search ---------------------------------------------------------------------------------
let results = [], at = 0;
function openSearch() { const d = by(".find"); if (!d.open) d.showModal(); by(".find input").select(); find(); }
function find() {
  const words = by(".find input").value.toLowerCase().split(/\s+/).filter(Boolean), hit = s => words.every(w => s.toLowerCase().includes(w));
  results = [];
  if (words.length) {
    for (const p of graph.projects) if (hit(p.name)) results.push({text: p.name, sub: "Project", go: () => go({scope: p.id, picked: ""})});
    const tasks = [...graph.tasks.values()].filter(t => hit([t.id, t.was.join(" "), t.title, t.projectName].join(" "))).sort((a, b) => a.done - b.done || G.order(a, b));
    for (const t of tasks.slice(0, 30)) results.push({text: t.title, sub: `${t.id} · ${t.projectName} · ${stateText(t)}`, go: () => choose(t.key)});
    const branches = [...graph.git.values()].filter(b => b.kind === "branch" && hit([b.id, b.name, b.title, b.projectName].join(" ")));
    for (const b of branches.reverse().slice(0, 8)) results.push({text: b.title, sub: [b.id, b.projectName, "branch", stateText(b)].filter(Boolean).join(" · "), go: () => choose(b.key)});
    for (const p of data.projects) for (const r of p.decisions || []) if (hit(`${r.ID} ${r.Decision} ${p.name}`) && results.length < 55) results.push({text: plain(r.Decision), sub: `${plain(r.ID)} · ${p.name} · decision`, go: () => { location.hash = `#/p/${encodeURIComponent(p.id)}/decisions`; }});
  }
  at = 0; list();
}
function list() {
  by("#found").innerHTML = results.map((r, i) => `<li role="option" id="r${i}" data-i="${i}" aria-selected="${i === at}">${esc(r.text)}<small>${esc(r.sub)}</small></li>`).join("") || (by(".find input").value.trim() ? "<li>Nothing found.</li>" : "");
  by(".find input").setAttribute("aria-activedescendant", results.length ? "r" + at : "");
  by(`#r${at}`)?.scrollIntoView({block: "nearest"});
}
function search() {
  const d = by(".find"), take = i => { if (results[i]) { d.close(); results[i].go(); } };
  by(".find input").addEventListener("input", find);
  by(".find input").addEventListener("keydown", e => {
    if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); at = (at + (e.key === "ArrowDown" ? 1 : -1) + results.length) % (results.length || 1); list(); }
    else if (e.key === "Enter") { e.preventDefault(); take(at); }
  });
  d.addEventListener("click", e => { const li = e.target.closest("[data-i]"); if (li) take(+li.dataset.i); else if (e.target === d) d.close(); });
}

return {
  show(d, l, s, p) { if (!ready) setup(d); show(l, s, p); },
  scope: s => go({scope: s, picked: ""}), search: openSearch,
  get projects() { return graph ? graph.projects : []; },
};
})();
