.pragma library

function clamp(v, a, b) { return Math.max(a, Math.min(b, v)); }

function clone(o) { return JSON.parse(JSON.stringify(o)); }

function bStart(b) { return b.lines[0].t; }

function bLast(b) { return b.lines[b.lines.length - 1].t; }

function lineEnd(b, k) { return k + 1 < b.lines.length ? b.lines[k + 1].t : b.end; }

function fmtT(t, cs) {
    var neg = t < 0; t = Math.abs(t);
    var c = Math.round(t * 100), m = Math.floor(c / 6000), s = (c % 6000) / 100;
    var ss = cs === false ? String(Math.floor(s)) : s.toFixed(2);
    if (s < 10) ss = "0" + ss;
    return (neg ? "−" : "") + m + ":" + ss;
}

function fmtOff(d) { return (d >= 0 ? "+" : "−") + Math.abs(d).toFixed(2) + " s"; }

function stamp(t) {
    var c = Math.round(Math.max(0, t) * 100), m = Math.floor(c / 6000), s = (c % 6000) / 100;
    return "[" + (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s.toFixed(2) + "]";
}

function median(a) {
    if (!a.length) return 0;
    a = a.slice().sort(function (x, y) { return x - y; });
    return a[Math.floor(a.length / 2)];
}

function segOnAt(segs, t) {
    for (var i = 0; i < segs.length; i++) if (t < segs[i].e || i === segs.length - 1) return segs[i].on;
    return true;
}

function segIndexAt(segs, t) {
    for (var i = 0; i < segs.length; i++) if (t < segs[i].e) return i;
    return segs.length - 1;
}

function mapT(segs, t) {
    var acc = 0;
    for (var i = 0; i < segs.length; i++) {
        var g = segs[i];
        if (t >= g.e && i < segs.length - 1) { if (g.on) acc += g.e - g.s; continue; }
        if (g.on) return { t: acc + Math.min(t, g.e) - g.s, cut: false };
        return { t: acc, cut: true };
    }
    return { t: acc, cut: false };
}

function parseEdit(text) {
    text = text.replace(/\r/g, "");
    var offset = 0;
    var mo = text.match(/\[offset:\s*([+-]?\d+)\s*\]/i);
    if (mo) offset = parseInt(mo[1], 10) / 1000;
    var rx = /\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]/g;
    var items = [], meta = [], plain = [], any = false, multi = false;
    var rows = text.split("\n");
    for (var i = 0; i < rows.length; i++) {
        var row = rows[i], stamps = [], m, last = 0;
        rx.lastIndex = 0;
        while ((m = rx.exec(row)) !== null) {
            if (m.index !== last) break;
            var frac = m[3] ? parseInt(m[3], 10) / Math.pow(10, m[3].length) : 0;
            stamps.push(parseInt(m[1], 10) * 60 + parseInt(m[2], 10) + frac);
            last = rx.lastIndex;
        }
        var tr = row.trim();
        if (stamps.length) {
            any = true;
            if (stamps.length > 1) multi = true;
            var txt = row.substring(last).replace(/<\d+:\d+(?:\.\d+)?>/g, "").trim();
            for (var j = 0; j < stamps.length; j++) items.push({ t: Math.max(0, stamps[j] - offset), s: txt });
        } else if (tr === "") {
            items.push({ brk: true });
            plain.push("");
        } else if (/^\[[a-z#]+:.*\]$/i.test(tr)) {
            if (!/^\[(offset|length)\s*:/i.test(tr)) meta.push(tr);
        } else {
            plain.push(tr);
        }
    }
    return { synced: any, items: items, meta: meta, plain: plain, multi: multi };
}

function buildLrc(blocks, meta, segs, mapped) {
    var rows = meta.slice();
    if (rows.length) rows.push("");
    var bs = [], dropped = 0;
    for (var i = 0; i < blocks.length; i++) {
        var b = blocks[i], L = [];
        for (var k = 0; k < b.lines.length; k++) {
            var m = mapped ? mapT(segs, b.lines[k].t) : { t: b.lines[k].t, cut: false };
            if (m.cut) { dropped++; continue; }
            L.push({ t: m.t, s: b.lines[k].s });
        }
        if (!L.length) continue;
        var e = mapped ? mapT(segs, b.end).t : b.end;
        if (e < L[L.length - 1].t + 0.05) e = L[L.length - 1].t + 0.05;
        bs.push({ lines: L, end: e, fixedEnd: b.fixedEnd });
    }
    for (i = 0; i < bs.length; i++) {
        var B = bs[i], nx = bs[i + 1];
        for (k = 0; k < B.lines.length; k++) rows.push(stamp(B.lines[k].t) + B.lines[k].s);
        if (B.fixedEnd && (!nx || nx.lines[0].t - B.end > 0.04)) rows.push(stamp(B.end));
        if (nx) rows.push("");
    }
    return { text: bs.length ? rows.join("\n") + "\n" : "", dropped: dropped };
}

function normBlocks(nb) {
    nb = nb.filter(function (b) { return b.lines && b.lines.length; });
    nb.forEach(function (b) { b.lines.sort(function (x, y) { return x.t - y.t; }); });
    nb.sort(function (x, y) { return bStart(x) - bStart(y); });
    for (var i = 0; i < nb.length; i++) {
        var b = nb[i], nx = nb[i + 1];
        if (nx && b.end > bStart(nx)) b.end = bStart(nx);
        if (b.end < bLast(b) + 0.05) b.end = bLast(b) + 0.05;
    }
    return nb;
}

function normSegs(dur, ns) {
    var o = [];
    for (var i = 0; i < ns.length; i++) {
        var s = ns[i];
        if (s.e - s.s < 0.02) continue;
        var L = o[o.length - 1];
        if (L && !L.on && !s.on) { L.e = s.e; continue; }
        o.push({ s: s.s, e: s.e, on: s.on });
    }
    if (!o.length) return [{ s: 0, e: dur, on: true }];
    o[0].s = 0;
    for (i = 1; i < o.length; i++) o[i].s = o[i - 1].e;
    o[o.length - 1].e = dur;
    return o;
}

function moveClamp(dur, nb, set, dt) {
    var lo = -Infinity, hi = Infinity;
    for (var i = 0; i < nb.length; i++) {
        var b = nb[i];
        if (!set[b.id]) continue;
        lo = Math.max(lo, -bStart(b));
        if (dur > 0) hi = Math.min(hi, dur - 0.05 - bLast(b));
        var pv = nb[i - 1], nx = nb[i + 1];
        if (pv && !set[pv.id]) lo = Math.max(lo, bLast(pv) + 0.1 - bStart(b));
        if (nx && !set[nx.id]) hi = Math.min(hi, bStart(nx) - 0.1 - bLast(b));
    }
    lo = Math.min(lo, 0); hi = Math.max(hi, 0);
    return clamp(dt, lo, hi);
}

function applyMove(nb, set, dt) {
    nb.forEach(function (b) {
        if (!set[b.id]) return;
        b.lines.forEach(function (l) { l.t += dt; });
        b.end += dt;
    });
}
