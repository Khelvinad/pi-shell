.pragma library
.import "SceneGeo.js" as Geo
// Buckets a layer's passes into cells (one group per pass/color/stroke/openness) and does cell range math

function build(passes, cell) {
    var b = {}, m = 0, uid = 0;
    for (var p = 0; p < passes.length; p++) {
        for (var k = 0; k < passes[p].length; k++) {
            var sp = passes[p][k], key = Math.floor(sp.x / cell) + "," + Math.floor(sp.y / cell);
            var groups = b[key] || (b[key] = []), g = null, open = sp.open ? 1 : 0;
            var gk = sp.g ? "g" + (uid++) : p + "|" + sp.c + "|" + (sp.sw || 0) + "|" + open;
            for (var q = 0; q < groups.length && !sp.g; q++) if (groups[q].gk === gk) { g = groups[q]; break; }
            if (!g) { g = { gk: gk, p: p, c: sp.c || "#ffffff", sw: sp.sw || 0, open: open, grad: sp.g || null, specs: [] }; groups.push(g); }
            g.specs.push(sp);
            m = Math.max(m, Geo.extent(sp));
        }
    }
    var keys = Object.keys(b);
    keys.sort(function(a, c) { return dist(a) - dist(c); });
    return { buckets: b, keys: keys, margin: m };
}
function dist(key) { var ij = key.split(","); return Math.abs(+ij[0] + 0.5) + Math.abs(+ij[1] + 0.5); }
function wrap(i, n) { return n > 0 ? ((i % n) + n) % n : i; }
function span(o, size, cell, m) { return [Math.floor((-o - m) / cell), Math.floor((size - o + m) / cell)]; }
