.pragma library
// awww transition settings: type metadata, bezier easing, CLI flags, preview geometry

var types = ["none", "simple", "fade", "left", "right", "top", "bottom", "wipe", "wave", "grow", "center", "outer", "any", "random"];
var icons = {
    none: "bolt", simple: "gradient", fade: "blur_on", left: "east", right: "west", top: "south", bottom: "north",
    wipe: "line_axis", wave: "waves", grow: "radio_button_checked", center: "filter_center_focus",
    outer: "trip_origin", any: "shuffle", random: "casino"
};
var defaultCurves = [
    { name: "awww", b: [0.54, 0, 0.34, 0.99] },
    { name: "Linear", b: [0, 0, 1, 1] },
    { name: "Ease", b: [0.25, 0.1, 0.25, 1] },
    { name: "Ease in-out", b: [0.42, 0, 0.58, 1] },
    { name: "Emphasized", b: [0.05, 0.7, 0.1, 1] },
    { name: "Snappy", b: [0.2, 0, 0, 1] }
];

function usesAngle(t) { return t === "wipe" || t === "wave"; }
function usesWave(t) { return t === "wave"; }
function usesPos(t) { return t === "grow" || t === "outer"; }
function usesCurve(t) { return t !== "none" && t !== "simple"; }
function usesFps(t) { return t !== "none"; }

function cloneCurves(list) {
    return list.map(function (c) { return { name: c.name, b: c.b.slice() }; });
}
function validCurve(c) {
    return c && typeof c.name === "string" && Array.isArray(c.b) && c.b.length === 4
        && c.b.every(function (v) { return typeof v === "number" && isFinite(v); });
}
function clampBezier(b) {
    return [Math.max(0, Math.min(1, b[0])), Math.max(-1, Math.min(2, b[1])), Math.max(0, Math.min(1, b[2])), Math.max(-1, Math.min(2, b[3]))];
}

function _bz(a, b, s) { var m = 1 - s; return 3 * m * m * s * a + 3 * m * s * s * b + s * s * s; }
function _bzd(a, b, s) { var m = 1 - s; return 3 * m * m * a + 6 * m * s * (b - a) + 3 * s * s * (1 - b); }
// cubic-bezier(x1,y1,x2,y2) value at time x
function ease(b, x) {
    if (x <= 0) return 0;
    if (x >= 1) return 1;
    var s = x;
    for (var i = 0; i < 6; i++) {
        var d = _bzd(b[0], b[2], s);
        if (Math.abs(d) < 1e-6) break;
        s -= (_bz(b[0], b[2], s) - x) / d;
    }
    if (!(s >= 0 && s <= 1) || Math.abs(_bz(b[0], b[2], s) - x) > 1e-4) {
        var lo = 0, hi = 1;
        for (var k = 0; k < 30; k++) { s = (lo + hi) / 2; if (_bz(b[0], b[2], s) < x) lo = s; else hi = s; }
    }
    return _bz(b[1], b[3], s);
}

function _n(v, d) { var s = (+v).toFixed(d); return s.indexOf(".") >= 0 ? s.replace(/0+$/, "").replace(/\.$/, ".0") : s; }

// c: { type, angle, posX, posY (0-1 from top), duration, bezier, fps (0 = monitor), wave: [w, h] }
function cliArgs(c, fpsVar) {
    var a = ["--transition-type=" + c.type];
    if (c.type === "none") return a.join(" ");
    a.push("--transition-fps=" + (c.fps > 0 ? String(Math.round(c.fps)) : fpsVar));
    if (usesCurve(c.type)) {
        a.push("--transition-duration=" + _n(c.duration, 2));
        a.push("--transition-bezier=" + c.bezier.map(function (v) { return _n(v, 3); }).join(","));
    }
    if (usesAngle(c.type)) a.push("--transition-angle=" + Math.round(c.angle));
    if (usesWave(c.type)) a.push("--transition-wave=" + Math.round(c.wave[0]) + "," + Math.round(c.wave[1]));
    if (usesPos(c.type)) a.push("--transition-pos=" + _n(c.posX, 3) + "," + _n(c.posY, 3), "--invert-y");
    return a.join(" ");
}

// Bash expression for how long awww needs (simple has no duration: 255 / step(2) frames)
function sleepExpr(c, fpsVar) {
    if (c.type === "none") return "0.1";
    if (c.type === "simple") return c.fps > 0 ? _n(128 / c.fps + 0.25, 2) : "$(awk -v f=\"" + fpsVar + "\" 'BEGIN{print 128/f+0.25}')";
    return _n(c.duration + 0.25, 2);
}

// Types "random" can pick: every concrete effect except none, simple, fade and any (grow/outer)
var randomPool = ["left", "right", "top", "bottom", "wipe", "wave", "grow", "center", "outer"];

// Picks a random type that is not `last` (the previous random pick)
function randomPick(rnd, last) {
    var pool = randomPool.filter(function (t) { return t !== last; });
    return pool[Math.min(pool.length - 1, Math.floor(rnd() * pool.length))];
}

// Resolves aliases and random picks (never repeating `last`); r.pick holds random's choice
function resolve(c, rnd, last) {
    var r = { type: c.type, angle: c.angle, posX: c.posX, posY: c.posY, wave: c.wave.slice(), pick: c.type };
    if (c.type === "random") {
        var pick = randomPick(rnd, last);
        var o = resolve({ type: pick, angle: rnd() * 360, posX: rnd(), posY: rnd(),
                          wave: [10 + rnd() * 90, 10 + rnd() * 90] }, rnd);
        o.pick = pick;
        return o;
    }
    switch (c.type) {
    case "left": r.type = "wipe"; r.angle = 180; break;
    case "right": r.type = "wipe"; r.angle = 0; break;
    case "top": r.type = "wipe"; r.angle = 90; break;
    case "bottom": r.type = "wipe"; r.angle = 270; break;
    case "center": r.type = "grow"; r.posX = 0.5; r.posY = 0.5; break;
    case "any": r.type = rnd() < 0.5 ? "grow" : "outer"; r.posX = rnd(); r.posY = rnd(); break;
    }
    if (r.type === "wipe") r.wave = [0, 0];
    return r;
}

// Transition progress { mode: old|new|alpha|path|inside|outside, ... } in screen px
function state(r, c, t, fps, W, H) {
    var frames = Math.floor(t * fps), tq = frames / fps;
    if (r.type === "none") return { mode: t > 0 ? "new" : "old" };
    if (r.type === "simple") return { mode: "alpha", a: Math.min(1, frames * 2 / 255) };
    var e = ease(c.bezier, Math.min(1, tq / Math.max(0.01, c.duration)));
    if (r.type === "fade") return { mode: "alpha", a: e };
    if (r.type === "grow" || r.type === "outer") {
        var cx = r.posX * W, cy = r.posY * H;
        var dx = cx < W / 2 ? W - 1 - cx : cx, dy = cy < H / 2 ? H - 1 - cy : cy;
        var dist = Math.sqrt(dx * dx + dy * dy);
        return { mode: r.type === "grow" ? "inside" : "outside", cx: cx, cy: cy, r: r.type === "grow" ? dist * e : dist * (1 - e) };
    }
    var ang = r.angle * Math.PI / 180, sn = Math.sin(ang), cs = Math.cos(ang);
    var R = Math.sqrt(W * W + H * H) / 2;
    var off0 = (Math.abs(sn) * W + Math.abs(cs) * H) * 2, off = off0 + (2 * R * R - off0) * e;
    return { mode: "path", pts: wavePoints(W / 2, H / 2, sn, cs, R, off / R - R, r.wave[0], r.wave[1]) };
}

// Region v <= sy*sin(u/sx) + front with v = y*sin - x*cos, u = x*sin + y*cos (centered, y down)
function wavePoints(cx, cy, sn, cs, R, front, sx, sy) {
    var D = R + 4 + Math.abs(sy), pts = [], n = sy > 0 && sx > 0 ? Math.min(400, Math.ceil(2 * D / Math.max(2, sx / 3))) : 1;
    function p(u, v) { pts.push([cx + u * sn - v * cs, cy + u * cs + v * sn]); }
    for (var i = 0; i <= n; i++) {
        var u = -D + 2 * D * i / n;
        p(u, front + (n > 1 ? Math.sin(u / sx) * sy : 0));
    }
    p(D, -D - Math.abs(sy) - R); p(-D, -D - Math.abs(sy) - R);
    return pts;
}

// Shader form of state() for reveal.frag (screen px, y down); mode 0 old, 1 new, 2 alpha, 3-4 circle, 5 wave
function uniforms(r, c, t, fps, W, H) {
    var o = { mode: 0, a: 0, cx: W / 2, cy: H / 2, rad: 0, sn: 0, cs: 1, front: 0, sx: 0, sy: 0 };
    if (t < 0) return o;
    var st = r.type === "grow" || r.type === "outer" || r.type === "none" || r.type === "simple" || r.type === "fade" ? state(r, c, t, fps, W, H) : null;
    if (st) {
        if (st.mode === "new") o.mode = 1;
        else if (st.mode === "alpha") { o.mode = 2; o.a = st.a; }
        else if (st.mode === "inside" || st.mode === "outside") { o.mode = st.mode === "inside" ? 3 : 4; o.cx = st.cx; o.cy = st.cy; o.rad = Math.max(0, st.r); }
        return o;
    }
    var frames = Math.floor(t * fps), tq = frames / fps;
    var e = ease(c.bezier, Math.min(1, tq / Math.max(0.01, c.duration)));
    var ang = r.angle * Math.PI / 180, R = Math.sqrt(W * W + H * H) / 2;
    o.mode = 5; o.sn = Math.sin(ang); o.cs = Math.cos(ang);
    var off0 = (Math.abs(o.sn) * W + Math.abs(o.cs) * H) * 2, off = off0 + (2 * R * R - off0) * e;
    o.front = off / R - R;
    if (r.wave[0] > 0 && r.wave[1] > 0) { o.sx = r.wave[0]; o.sy = r.wave[1]; }
    return o;
}

// Seconds awww needs for a resolved config (end of the reveal)
function length(r, c, fps) {
    if (r.type === "none") return 0;
    if (r.type === "simple") return 128 / Math.max(1, fps);
    return c.duration;
}

// awww flags for a resolved config (no random, no aliases) so awww draws what the shell reveals
function resolvedArgs(r, c, fpsVar) {
    return cliArgs({ type: r.type, angle: r.angle, posX: r.posX, posY: r.posY, wave: r.wave,
                     duration: c.duration, bezier: c.bezier, fps: c.fps }, fpsVar);
}

// Eased progress (0-1) of a curve transition at t, quantized to awww's steps like uniforms()
function progress(r, c, t, fps) {
    if (t <= 0) return 0;
    var tq = Math.floor(t * fps) / fps;
    return ease(c.bezier, Math.min(1, tq / Math.max(0.01, c.duration)));
}

// Window-local reveal: the window plays the transition in its own coordinates, timed by the screen front
function _local(t) { return t === "grow" || t === "outer" || t === "wipe" || t === "wave"; }
function windowPlan(r, W, H, rect) {
    var p = { eIn: 0, eOut: 1 };
    if (!r || !_local(r.type) || !rect || !(rect.w > 0) || !(rect.h > 0)) return p;
    var x0 = rect.x, y0 = rect.y, x1 = rect.x + rect.w, y1 = rect.y + rect.h;
    var corners = [[x0, y0], [x1, y0], [x0, y1], [x1, y1]];
    var lo, hi;
    if (r.type === "grow" || r.type === "outer") {
        var cx = r.posX * W, cy = r.posY * H;
        var dx = cx < W / 2 ? W - 1 - cx : cx, dy = cy < H / 2 ? H - 1 - cy : cy;
        var dist = Math.max(1, Math.sqrt(dx * dx + dy * dy));
        var nx = Math.max(x0, Math.min(x1, cx)), ny = Math.max(y0, Math.min(y1, cy));
        var dmin = Math.sqrt((nx - cx) * (nx - cx) + (ny - cy) * (ny - cy)), dmax = 0;
        corners.forEach(function (q) { dmax = Math.max(dmax, Math.sqrt((q[0] - cx) * (q[0] - cx) + (q[1] - cy) * (q[1] - cy))); });
        // grow: new inside radius dist*e; outer: new outside radius dist*(1-e)
        if (r.type === "grow") { lo = dmin / dist; hi = dmax / dist; }
        else { lo = 1 - dmax / dist; hi = 1 - dmin / dist; }
    } else {
        var ang = r.angle * Math.PI / 180, sn = Math.sin(ang), cs = Math.cos(ang);
        var R = Math.sqrt(W * W + H * H) / 2;
        var off0 = (Math.abs(sn) * W + Math.abs(cs) * H) * 2;
        var A = off0 / R - R, B = (2 * R * R - off0) / R;   // front(e) = A + B*e (uniforms())
        var amp = r.wave && r.wave[0] > 0 && r.wave[1] > 0 ? r.wave[1] : 0;
        var vmin = Infinity, vmax = -Infinity;
        corners.forEach(function (q) {
            var v = (q[1] - H / 2) * sn - (q[0] - W / 2) * cs;
            vmin = Math.min(vmin, v); vmax = Math.max(vmax, v);
        });
        lo = (vmin - amp - A) / B; hi = (vmax + amp - A) / B;
    }
    lo = Math.max(0, Math.min(1, lo)); hi = Math.max(0, Math.min(1, hi));
    // A window the front crosses almost at once (thin strip) still gets a short sweep of its own
    if (hi - lo < 0.06) { lo = Math.max(0, Math.min(0.94, (lo + hi) / 2 - 0.03)); hi = lo + 0.06; }
    p.eIn = lo; p.eOut = hi;
    return p;
}
// Shader uniforms (window device px, origin at the window's top-left) for screen progress e
function localUniforms(r, plan, e, w, h) {
    var o = { mode: 0, a: 0, cx: w / 2, cy: h / 2, rad: 0, sn: 0, cs: 1, front: 0, sx: 0, sy: 0 };
    var p = (e - plan.eIn) / Math.max(1e-3, plan.eOut - plan.eIn);
    if (p <= 0) return o;
    if (p >= 1) { o.mode = 1; return o; }
    var corners = [[0, 0], [w, 0], [0, h], [w, h]];
    if (r.type === "grow" || r.type === "outer") {
        var cx = r.posX * w, cy = r.posY * h, dmax = 0;
        corners.forEach(function (q) { dmax = Math.max(dmax, Math.sqrt((q[0] - cx) * (q[0] - cx) + (q[1] - cy) * (q[1] - cy))); });
        dmax += 1;
        o.cx = cx; o.cy = cy;
        if (r.type === "grow") { o.mode = 3; o.rad = dmax * p; } else { o.mode = 4; o.rad = dmax * (1 - p); }
        return o;
    }
    var ang = r.angle * Math.PI / 180;
    o.sn = Math.sin(ang); o.cs = Math.cos(ang);
    var vmin = Infinity, vmax = -Infinity;
    corners.forEach(function (q) {
        var v = (q[1] - h / 2) * o.sn - (q[0] - w / 2) * o.cs;
        vmin = Math.min(vmin, v); vmax = Math.max(vmax, v);
    });
    o.mode = 5;
    o.front = vmin - 1 + (vmax - vmin + 2) * p;
    return o;
}
