.pragma library
// Smart widget layout: free area (screen minus bars), alignment, equal spacing, no overlaps

function area(W, H, ins) {
    return { l: ins.left, t: ins.top, r: W - ins.right, b: H - ins.bottom };
}

function _ax(horizontal) {
    return horizontal ? { p: "x", s: "w", q: "y", z: "h", lo: "l", hi: "r" } : { p: "y", s: "h", q: "x", z: "w", lo: "t", hi: "b" };
}

function _line(horizontal, at, from, to, kind) {
    return horizontal ? { x1: at, y1: from, x2: at, y2: to, kind: kind } : { x1: from, y1: at, x2: to, y2: at, kind: kind };
}

function _span(r, o, k) { return [Math.min(r[k.q], o[k.q]), Math.max(r[k.q] + r[k.z], o[k.q] + o[k.z])]; }

function _moveCands(r, others, a, horizontal) {
    var k = _ax(horizontal), lo = a[k.lo], hi = a[k.hi], size = r[k.s], out = [];
    var full = [a[horizontal ? "t" : "l"], a[horizontal ? "b" : "r"]];
    out.push({ v: lo, g: [_line(horizontal, lo, full[0], full[1], "area")] });
    out.push({ v: hi - size, g: [_line(horizontal, hi, full[0], full[1], "area")] });
    out.push({ v: (lo + hi - size) / 2, g: [_line(horizontal, (lo + hi) / 2, full[0], full[1], "center")] });
    others.forEach(function (o) {
        var o0 = o[k.p], o1 = o0 + o[k.s], sp = _span(r, o, k);
        out.push({ v: o0, g: [_line(horizontal, o0, sp[0], sp[1], "align")] });
        out.push({ v: o1 - size, g: [_line(horizontal, o1, sp[0], sp[1], "align")] });
        out.push({ v: (o0 + o1 - size) / 2, g: [_line(horizontal, (o0 + o1) / 2, sp[0], sp[1], "align")] });
        out.push({ v: o1, g: [_line(horizontal, o1, sp[0], sp[1], "touch")] });
        out.push({ v: o0 - size, g: [_line(horizontal, o0, sp[0], sp[1], "touch")] });
    });
    var sorted = others.slice().sort(function (p, q) { return p[k.p] - q[k.p]; });
    for (var i = 0; i < sorted.length; i++) {
        for (var j = i + 1; j < sorted.length; j++) {
            var A = sorted[i], B = sorted[j], a1 = A[k.p] + A[k.s], b0 = B[k.p];
            if (b0 - a1 < size) continue;
            var pos = (a1 + b0 - size) / 2, mid = r[k.q] + r[k.z] / 2;
            out.push({ v: pos, g: [_line(!horizontal, mid, a1, pos, "equal"), _line(!horizontal, mid, pos + size, b0, "equal")] });
        }
    }
    return out;
}

function _best(cands, v, thr) {
    var best = null;
    cands.forEach(function (c) {
        var d = Math.abs(c.v - v);
        if (d <= thr && (!best || d < best.d)) best = { v: c.v, d: d, g: c.g };
    });
    return best;
}

function _clamp(v, lo, hi) { return Math.max(lo, Math.min(Math.max(lo, hi), v)); }

function snapMove(r, others, a, thr) {
    var bx = _best(_moveCands(r, others, a, true), r.x, thr);
    var by = _best(_moveCands(r, others, a, false), r.y, thr);
    var x = _clamp(Math.round(bx ? bx.v : r.x), a.l, a.r - r.w);
    var y = _clamp(Math.round(by ? by.v : r.y), a.t, a.b - r.h);
    return { x: x, y: y, guides: (bx ? bx.g : []).concat(by ? by.g : []) };
}

function overlaps(r, o) { return r.x < o.x + o.w - 0.5 && r.x + r.w > o.x + 0.5 && r.y < o.y + o.h - 0.5 && r.y + r.h > o.y + 0.5; }

function _fits(r, others, a) {
    if (r.x < a.l - 0.5 || r.y < a.t - 0.5 || r.x + r.w > a.r + 0.5 || r.y + r.h > a.b + 0.5) return false;
    for (var i = 0; i < others.length; i++) if (overlaps(r, others[i])) return false;
    return true;
}

function resolveOverlap(r, others, a) {
    if (_fits(r, others, a)) return { x: r.x, y: r.y };
    var cands = [];
    others.forEach(function (o) {
        cands.push({ x: o.x - r.w, y: r.y }, { x: o.x + o.w, y: r.y }, { x: r.x, y: o.y - r.h }, { x: r.x, y: o.y + o.h });
    });
    var best = null;
    cands.forEach(function (c) {
        var t = { x: c.x, y: c.y, w: r.w, h: r.h };
        if (!_fits(t, others, a)) return;
        var d = Math.hypot(c.x - r.x, c.y - r.y);
        if (!best || d < best.d) best = { x: c.x, y: c.y, d: d };
    });
    if (best) return { x: best.x, y: best.y };
    for (var step = 8; step < Math.max(a.r - a.l, a.b - a.t); step += 8) {
        for (var dx = -step; dx <= step; dx += 8) {
            for (var dy = -step; dy <= step; dy += 8) {
                if (Math.abs(dx) !== step && Math.abs(dy) !== step) continue;
                var tr = { x: r.x + dx, y: r.y + dy, w: r.w, h: r.h };
                if (_fits(tr, others, a)) return { x: tr.x, y: tr.y };
            }
        }
    }
    return { x: _clamp(r.x, a.l, a.r - r.w), y: _clamp(r.y, a.t, a.b - r.h) };
}

function _edgeCands(r, others, a, horizontal, far) {
    var k = _ax(horizontal), out = [], start = r[k.p], end = start + r[k.s];
    var full = [a[horizontal ? "t" : "l"], a[horizontal ? "b" : "r"]];
    out.push({ v: far ? a[k.hi] : a[k.lo], g: [_line(horizontal, far ? a[k.hi] : a[k.lo], full[0], full[1], "area")] });
    others.forEach(function (o) {
        var o0 = o[k.p], o1 = o0 + o[k.s], sp = _span(r, o, k);
        [o0, o1].forEach(function (e) { out.push({ v: e, g: [_line(horizontal, e, sp[0], sp[1], "align")] }); });
        var matched = far ? start + o[k.s] : end - o[k.s];
        out.push({ v: matched, g: [_line(horizontal, matched, sp[0], sp[1], "size")] });
    });
    return out;
}

function snapResize(r, mode, others, a, thr, minSize, aspect) {
    var out = { x: r.x, y: r.y, w: r.w, h: r.h, guides: [] };
    function edge(horizontal, far) {
        var k = _ax(horizontal), raw = far ? r[k.p] + r[k.s] : r[k.p];
        var b = _best(_edgeCands(r, others, a, horizontal, far), raw, thr);
        var v = b ? b.v : raw;
        v = far ? Math.min(v, a[k.hi]) : Math.max(v, a[k.lo]);
        var size = far ? v - r[k.p] : r[k.p] + r[k.s] - v;
        size = Math.max(minSize, Math.round(size));
        out[k.s] = size;
        if (!far) out[k.p] = r[k.p] + r[k.s] - size;
        if (b) out.guides = out.guides.concat(b.g);
    }
    if (mode.right || mode.left) edge(true, !!mode.right);
    if (aspect > 0) {
        out.h = Math.round(out.w / aspect);
        if (mode.top) out.y = r.y + r.h - out.h;
    } else if (mode.bottom || mode.top) edge(false, !!mode.bottom);
    return out;
}
