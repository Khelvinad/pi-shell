.pragma library
.import "SceneGeo.js" as Geo
.import "GenKit.js" as Kit
// Sunset valley: a bounded world, wide enough for a long pan, built only from M3 shapes

var bg = "#24173f";
var bands = ["#2f1b4b", "#43205a", "#5e2865", "#7d316b", "#a03d6c", "#c64f68", "#e2675f", "#f28a5c", "#f9ae64", "#fdd07a"];
var camX = 2.2, camY = 0.28;

function pine(out, x, base, h, c, trunk) {
    if (trunk) out.push({ n: "Square", x: x, y: base - 0.09 * h, w: 0.08 * h, h: 0.22 * h, c: trunk });
    var tiers = [[0.74, 0.3, 0.12], [0.6, 0.28, 0.3], [0.46, 0.27, 0.48], [0.32, 0.26, 0.66]];
    for (var i = 0; i < 4; i++)
        out.push({ n: "Triangle", x: x, y: base - (tiers[i][2] + tiers[i][1] / 2) * h, w: tiers[i][0] * h, h: tiers[i][1] * h, c: c });
}
function forest(r, out, ells, half, step, hMin, hMax, c, trunk, sink, gap) {
    var x = -half, on = true, until = x + Geo.range(r, 0.1, 0.5) * half;
    while (x < half) {
        if (x > until) { on = !on; until = x + (on ? Geo.range(r, 0.15, 0.45) : Geo.range(r, 0.04, 0.2)) * half; }
        if (on && !(gap && Math.abs(x - gap[0]) < gap[1])) pine(out, x, Kit.surface(ells, x) + sink, Geo.range(r, hMin, hMax), c, trunk);
        x += step * Geo.range(r, 0.6, 1.4);
    }
}
function rocks(r, body, lit, ells, half, step, wMin, wMax, c, cl) {
    var kinds = ["Cookie6Sided", "Pentagon", "Gem", "Puffy", "ClamShell", "Cookie9Sided", "Bun"];
    for (var x = -half; x < half; x += step * Geo.range(r, 0.5, 1.6)) {
        if (r() < 0.45) continue;
        var w = Geo.range(r, wMin, wMax), h = w * Geo.range(r, 0.45, 0.7), n = Geo.pick(r, kinds);
        var y = Kit.surface(ells, x) + h * 0.18, rot = Geo.range(r, -8, 8);
        body.push({ n: n, x: x, y: y - h / 2, w: w, h: h, rot: rot, c: c });
        lit.push({ n: n, x: x + w * 0.12, y: y - h * 0.62, w: w * 0.55, h: h * 0.45, rot: rot, c: cl });
    }
}
function bushes(r, out, ells, half, step, size, c) {
    for (var x = -half; x < half; x += step * Geo.range(r, 0.4, 1.6)) {
        if (r() < 0.5) continue;
        var s = size * Geo.range(r, 0.6, 1.3);
        out.push({ n: Geo.pick(r, ["SoftBurst", "Cookie12Sided", "Flower", "Clover8Leaf"]), x: x, y: Kit.surface(ells, x) + s * 0.15, w: s * 1.4, h: s, rot: Geo.range(r, 0, 40), c: c });
    }
}
function mountains(r, W, H, half, sunX, peakMin, peakMax, base, wMin, wMax, c, capC, capP) {
    var body = [], caps = [];
    for (var x = -half - wMax / 2; x < half + wMax / 2; x += Geo.range(r, 0.12, 0.22) * W) {
        var w = Geo.range(r, wMin, wMax) * W, peak = Geo.range(r, peakMin, peakMax) * H;
        if (Math.abs(x - sunX) < 0.25 * W) peak = Math.max(peak, 0.06 * H);
        var h = base * H + Geo.range(r, 0, 0.06) * H - peak, n = r() < 0.75 ? "Triangle" : "Arrow";
        body.push({ n: n, x: x, y: peak + h / 2, w: w, h: h, c: c });
        if (capC && r() < capP) caps.push({ n: n, x: x, y: peak + h * 0.155, w: w * 0.3, h: h * 0.3, c: capC });
    }
    return [body, caps];
}
function cloud(r, out, cx, cy, w, c) {
    out.push({ n: "Pill", x: cx, y: cy, w: w, h: w * 0.24, c: c });
    var puffs = 2 + Math.floor(r() * 3);
    for (var i = 0; i < puffs; i++) {
        var s = w * Geo.range(r, 0.26, 0.46), px = cx + Geo.range(r, -0.28, 0.28) * w;
        out.push({ n: Geo.pick(r, ["Circle", "Puffy", "Cookie9Sided", "Bun"]), x: px, y: cy - s * 0.32, w: s, h: s * 0.9, rot: Geo.range(r, 0, 360), c: c });
    }
}
function clouds(r, W, H, half, sunX, sunY, count, wMin, wMax, yMin, yMax, far, near, a) {
    var out = [];
    for (var i = 0; i < count; i++) {
        var x = Geo.range(r, -half, half), y = Geo.range(r, yMin, yMax) * H;
        if (Math.abs(x - sunX) < 0.3 * W && y > sunY - 0.3 * H) continue;
        var lit = Math.max(0, 1 - Math.abs(x - sunX) / (0.9 * W));
        cloud(r, out, x, y, Geo.range(r, wMin, wMax) * W, Geo.alpha(Geo.mix(far, near, Math.round(lit * 3) / 3), a));
    }
    return out;
}
function build(W, H, seed) {
    var r = Geo.rng(seed || 11), u = H / 1000;
    var half = function(d) { return W / 2 + camX * W * d + 0.1 * W; };
    var sunX = 0.22 * W, sunY = 0.02 * H, L = [];
    var add = function(d, cell, passes, bake) { L.push(Kit.layer(d, cell, passes, bake)); };
    var far = function(x, y) { return Math.hypot((x - sunX) / 1.3, y - sunY) > 0.7 * W; };
    add(0.04, 3000 * u, [Kit.halo(sunX, sunY, 1.5 * Math.max(W, H), 0.2 * H, 1.3, bands),
        Kit.specks(r, 90 * W / H, -half(0.04), half(0.04), -0.56 * H, -0.1 * H, 2.5 * u, 7 * u, ["Sunny", "Diamond", "Cookie4Sided", "Circle", "Clover4Leaf"],
            [Geo.alpha("#ffe3ee", 0.35), Geo.alpha("#ffe3ee", 0.6), Geo.alpha("#ffe3ee", 0.85)], far),
        [{ n: "Cookie12Sided", x: sunX, y: sunY, w: 0.36 * H, h: 0.36 * H, rot: 8, c: Geo.alpha("#ffcf7f", 0.35) },
        { n: "VerySunny", x: sunX, y: sunY, w: 0.27 * H, h: 0.27 * H, rot: 11, c: Geo.alpha("#ffdc8f", 0.6) },
        { n: "Circle", x: sunX, y: sunY, w: 0.19 * H, h: 0.19 * H, c: "#fff0c4" }]], true);
    add(0.1, 700 * u, [clouds(r, W, H, half(0.1), sunX, sunY, 12, 0.1, 0.2, -0.44, -0.16, "#e58aa0", "#ffc39a", 0.6)]);
    add(0.16, 900 * u, [clouds(r, W, H, half(0.16), sunX, sunY, 7, 0.18, 0.3, -0.5, -0.3, "#b85a88", "#f39a8c", 0.82)]);
    add(0.22, 700 * u, mountains(r, W, H, half(0.22), sunX, -0.24, -0.06, 0.34, 0.24, 0.42, "#8e4f7f", "#f2b3ae", 0.6));
    add(0.32, 700 * u, mountains(r, W, H, half(0.32), sunX, -0.08, 0.06, 0.44, 0.2, 0.36, "#6b3b6b", null, 0));
    add(0.42, 800 * u, [Kit.ground(r, half(0.42), 0.19 * H, 0.03 * H, 0.5 * W, 0.9 * W, 0.8 * H, "#52305c")]);
    var g1 = Kit.ground(r, half(0.52), 0.26 * H, 0.015 * H, 0.6 * W, 1.0 * W, 0.9 * H, "#3f2349"), t1 = [];
    forest(r, t1, g1, half(0.52), 0.013 * W, 0.045 * H, 0.085 * H, "#3f2349", null, 0.006 * H);
    add(0.52, 600 * u, [g1, t1]);
    var g2 = Kit.ground(r, half(0.68), 0.34 * H, 0.02 * H, 0.8 * W, 1.3 * W, 1.1 * H, "#2d1a39"), t2 = [], r2 = [], h2 = [];
    forest(r, t2, g2, half(0.68), 0.03 * W, 0.1 * H, 0.2 * H, "#25142f", "#25142f", 0.01 * H, [sunX, 0.1 * W]);
    rocks(r, r2, h2, g2, half(0.68), 0.12 * W, 0.04 * W, 0.08 * W, "#3b2447", "#55345e");
    add(0.68, 600 * u, [g2, t2, r2, h2]);
    var g3 = Kit.ground(r, half(1.0), 0.43 * H, 0.03 * H, 1.2 * W, 1.8 * W, 1.4 * H, "#170d20"), t3 = [], r3 = [], h3 = [], b3 = [];
    bushes(r, b3, g3, half(1.0), 0.06 * W, 0.05 * H, "#1d1127");
    forest(r, t3, g3, half(1.0), 0.075 * W, 0.22 * H, 0.4 * H, "#120a19", "#0e0814", 0.02 * H, [0.12 * W, 0.3 * W]);
    rocks(r, r3, h3, g3, half(1.0), 0.25 * W, 0.1 * W, 0.2 * W, "#21142b", "#2f1d3b");
    add(1.0, 600 * u, [g3, b3, t3, r3, h3]);
    var t4 = [];
    for (var x = -half(1.4); x < half(1.4); x += Geo.range(r, 1.2, 2.2) * W) pine(t4, x, 0.64 * H, Geo.range(r, 0.75, 0.95) * H, "#0b0610", "#0b0610");
    add(1.4, 700 * u, [t4]);
    return { bg: bg, bounded: true, maxX: camX * W, maxY: camY * H, layers: L };
}
