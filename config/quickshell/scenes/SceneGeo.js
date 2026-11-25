.pragma library
// Seeded randoms, color mixing, bbox-normalized M3 outlines; spec {n, x, y, w, h, rot, c, sw}, x/y = center

function rng(seed) {
    var a = seed >>> 0;
    return function() {
        a = (a + 0x6D2B79F5) >>> 0;
        var t = a;
        t = Math.imul(t ^ (t >>> 15), t | 1);
        t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
}
function range(r, a, b) { return a + (b - a) * r(); }
function pick(r, list) { return list[Math.floor(r() * list.length) % list.length]; }

function hex2(v) { var s = Math.round(Math.max(0, Math.min(255, v))).toString(16); return s.length < 2 ? "0" + s : s; }
function parse(c) { return [parseInt(c.substr(1, 2), 16), parseInt(c.substr(3, 2), 16), parseInt(c.substr(5, 2), 16)]; }
function mix(a, b, t) {
    var A = parse(a), B = parse(b);
    return "#" + hex2(A[0] + (B[0] - A[0]) * t) + hex2(A[1] + (B[1] - A[1]) * t) + hex2(A[2] + (B[2] - A[2]) * t);
}
function alpha(c, o) { return "#" + hex2(o * 255) + c.substr(1); }

var preRot = { Pill: -45, Oval: -45 };
var unitCache = {};
function unit(lib, name) {
    var key = name + ":" + lib.count;
    if (unitCache[key]) return unitCache[key];
    var p = lib.get(name), a = (preRot[name] || 0) * Math.PI / 180, c = Math.cos(a), s = Math.sin(a);
    var q = [], x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9;
    for (var i = 0; i < p.length; i++) {
        var x = p[i][0] * c - p[i][1] * s, y = -(p[i][0] * s + p[i][1] * c);
        q.push([x, y]);
        x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
    }
    var w = x1 - x0, h = y1 - y0;
    for (var k = 0; k < q.length; k++) q[k] = [(q[k][0] - x0) / w - 0.5, (q[k][1] - y0) / h - 0.5];
    unitCache[key] = q;
    return q;
}

function extent(sp) { return Math.hypot(sp.w, sp.h) / 2 + (sp.sw || 0); }
function units(lib) {
    var out = {};
    for (var i = 0; i < lib.names.length; i++) out[lib.names[i]] = unit(lib, lib.names[i]);
    return out;
}
