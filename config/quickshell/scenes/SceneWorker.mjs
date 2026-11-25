// Turns cell buckets into compact SVG paths off the GUI thread (M3 unit shapes or free polygons, open strokes, gradient geometry), nearest cells first, in ~12 ms chunks
let units = null;

function points(sp) {
    if (sp.pts) return sp.pts;
    const u = units[sp.n] || units.Circle, out = [];
    const want = Math.max(8, Math.min(u.length, (sp.w + sp.h) * 0.5, sp.q || 1e9));   // sp.q caps the outline points
    const step = Math.max(1, Math.round(u.length / want));
    for (let i = 0; i < u.length; i += step) out.push([u[i][0] * sp.w, u[i][1] * sp.h]);
    return out;
}
function outline(sp, ox, oy) {
    const a = (sp.rot || 0) * Math.PI / 180, c = Math.cos(a), s = Math.sin(a), pts = points(sp), out = [];
    for (const q of pts) out.push((sp.x - ox + q[0] * c - q[1] * s).toFixed(1) + " " + (sp.y - oy + q[0] * s + q[1] * c).toFixed(1));
    return "M" + out[0] + "L" + out.slice(1).join(" ") + (sp.open ? "" : "Z");
}
function gradient(g, sp, ox, oy) {
    const hw = sp.w / 2, hh = sp.h / 2, a = (sp.rot || 0) * Math.PI / 180, c = Math.cos(a), s = Math.sin(a);
    const at = (fx, fy) => [sp.x - ox + fx * hw * c - fy * hh * s, sp.y - oy + fx * hw * s + fy * hh * c];
    if (g.t === "l") { const p = at(g.x1, g.y1), q = at(g.x2, g.y2); return { t: "l", x1: p[0], y1: p[1], x2: q[0], y2: q[1], s: g.s }; }
    const ctr = at(g.cx || 0, g.cy || 0), foc = at(g.fx !== undefined ? g.fx : (g.cx || 0), g.fy !== undefined ? g.fy : (g.cy || 0));
    return { t: "r", x1: ctr[0], y1: ctr[1], r: (g.r || 1) * Math.max(hw, hh), fx: foc[0], fy: foc[1], s: g.s };
}
function cellGroups(groups, ox, oy) {
    return groups.map(g => ({ p: g.p, c: g.c, sw: g.sw, open: g.open, d: g.specs.map(sp => outline(sp, ox, oy)).join(""),
        g: g.grad ? gradient(g.grad, g.specs[0], ox, oy) : null }));
}

WorkerScript.onMessage = function(m) {
    if (m.units) { units = m.units; return; }
    let chunk = {}, t = Date.now();
    for (const k of m.keys) {
        const ij = k.split(",");
        chunk[k] = cellGroups(m.buckets[k], ij[0] * m.cell, ij[1] * m.cell);
        if (Date.now() - t > 12) {
            WorkerScript.sendMessage({ job: m.job, geo: chunk, done: false });
            chunk = {}; t = Date.now();
        }
    }
    WorkerScript.sendMessage({ job: m.job, geo: chunk, done: true });
};
