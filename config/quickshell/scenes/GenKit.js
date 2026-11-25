.pragma library
.import "SceneGeo.js" as Geo
// Building blocks shared by the scene generators: layers, rolling ground, surface lookup and halo bands

function layer(d, cell, passes, bake) { return { depth: d, cell: Math.round(cell), wrapX: 0, wrapY: 0, passes: passes, bake: !!bake }; }
// Soft layers (gradients fading to transparent) need no curve anti-aliasing when baked: far cheaper to bake
function softLayer(d, cell, passes) { var l = layer(d, cell, passes, true); l.curve = false; return l; }
function ellipse(cx, top, w, h, c) { return { n: "Circle", x: cx, y: top + h / 2, w: w, h: h, c: c }; }
function surface(ells, x) {
    var best = 1e9;
    for (var i = 0; i < ells.length; i++) {
        var e = ells[i], t = (x - e.x) / (e.w / 2);
        if (Math.abs(t) < 1) best = Math.min(best, e.y - e.h / 2 * Math.sqrt(1 - t * t));
    }
    return best;
}
function ground(r, half, top, jitter, wMin, wMax, h, c) {
    var out = [], x = -half - wMax / 2;
    while (x < half + wMax / 2) {
        var w = Geo.range(r, wMin, wMax);
        out.push(ellipse(x, top + Geo.range(r, -jitter, jitter), w, h, c));
        x += w * Geo.range(r, 0.3, 0.45);
    }
    return out;
}
function halo(cx, cy, outer, inner, stretch, colors) {
    var out = [];
    for (var i = 0; i < colors.length; i++) {
        var R = outer * Math.pow(inner / outer, i / (colors.length - 1));
        out.push({ n: "Circle", x: cx, y: cy, w: R * 2 * stretch, h: R * 2, c: colors[i] });
    }
    return out;
}
function specks(r, n, x0, x1, y0, y1, s0, s1, names, colors, keep) {
    var out = [];
    for (var i = 0; i < n; i++) {
        var x = Geo.range(r, x0, x1), y = Geo.range(r, y0, y1), s = Geo.range(r, s0, s1);
        if (keep && !keep(x, y)) continue;
        out.push({ n: Geo.pick(r, names), x: x, y: y, w: s, h: s, rot: Geo.range(r, 0, 90), c: colors[i % colors.length] });
    }
    return out;
}
