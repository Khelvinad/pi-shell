.pragma library
// Bar editor math: module layouts across bars (a module may sit on several bars) and zone boundaries along a bar

function cloneState(st) {
    var ex = {};
    for (var e in st.extras) ex[e] = { start: st.extras[e].start.slice(), center: st.extras[e].center.slice(), end: st.extras[e].end.slice() };
    return {
        island: st.island.slice(),
        notch: { left: st.notch.left.slice(), center: st.notch.center.slice(), right: st.notch.right.slice() },
        extras: ex
    };
}

function _drop(list, key) {
    var i = list.indexOf(key);
    if (i !== -1) list.splice(i, 1);
}

function _insert(list, key, before) {
    var i = before !== "" ? list.indexOf(before) : -1;
    if (i < 0) list.push(key); else list.splice(i, 0, key);
}

function _hostDrop(n, key, islandMode, both) {
    if (both || islandMode) _drop(n.island, key);
    if (both || !islandMode) { _drop(n.notch.left, key); _drop(n.notch.center, key); _drop(n.notch.right, key); }
}

function _barDrop(n, bar, key, islandMode, both) {
    if (bar === "") { _hostDrop(n, key, islandMode, both); return; }
    var e = n.extras[bar];
    if (e) { _drop(e.start, key); _drop(e.center, key); _drop(e.end, key); }
}

function _hostHas(n, key, islandMode) {
    return islandMode ? n.island.indexOf(key) !== -1
        : (n.notch.left.indexOf(key) !== -1 || n.notch.center.indexOf(key) !== -1 || n.notch.right.indexOf(key) !== -1);
}

function tentative(st, key, fromBar, target, islandMode) {
    var n = cloneState(st);
    var within = fromBar === target.bar;
    if (fromBar !== null) _barDrop(n, fromBar, key, islandMode, !within);
    if (!within) _barDrop(n, target.bar, key, islandMode, false);
    var list = target.bar !== "" ? n.extras[target.bar][target.zone]
        : (target.zone === "island" ? n.island : n.notch[target.zone]);
    _insert(list, key, target.before);
    if (target.bar === "") {
        if (!_hostHas(n, key, !islandMode)) {
            if (islandMode) n.notch.right.push(key); else n.island.push(key);
        }
    }
    return n;
}

function barHas(st, bar, key) {
    if (bar !== "") {
        var e = st.extras[bar];
        return !!e && (e.start.indexOf(key) !== -1 || e.center.indexOf(key) !== -1 || e.end.indexOf(key) !== -1);
    }
    return st.island.indexOf(key) !== -1 || st.notch.left.indexOf(key) !== -1 || st.notch.center.indexOf(key) !== -1 || st.notch.right.indexOf(key) !== -1;
}

function listFor(st, bar, zone) {
    if (bar !== "") return st.extras[bar] ? st.extras[bar][zone] : [];
    return zone === "island" ? st.island : st.notch[zone];
}

function zoneBounds(a0, a1, groupSpans, pad) {
    var g = groupSpans;
    var W = a1 - a0;
    var cStart = g[1].empty ? a0 + W / 2 : g[1].x0, cEnd = g[1].empty ? a0 + W / 2 : g[1].x1;
    var lEnd = g[0].empty ? a0 : g[0].x1, rStart = g[2].empty ? a1 : g[2].x0;
    function clampTo(base, lo, hi) {
        if (lo + pad > hi - pad) return (lo + hi) / 2;
        return Math.max(lo + pad, Math.min(hi - pad, base));
    }
    return [clampTo(a0 + W / 3, lEnd, cStart), clampTo(a0 + W * 2 / 3, cEnd, rStart)];
}

function zoneRect(b, z) {
    var r = b.rect;
    return b.vert ? Qt.rect(r.x - 2, z.a0 + 4, r.width + 4, Math.max(0, z.a1 - z.a0 - 8))
                  : Qt.rect(z.a0 + 4, r.y - 2, Math.max(0, z.a1 - z.a0 - 8), r.height + 4);
}

function caretRect(b, zone, cands, before) {
    var t = 3, r = b.rect, z = null, i;
    for (i = 0; i < b.zoneList.length; i++) if (b.zoneList[i].zone === zone) z = b.zoneList[i];
    var at = z ? (z.a0 + z.a1) / 2 : 0, bi = -1;
    for (i = 0; i < cands.length; i++) if (cands[i].key === before) bi = i;
    if (bi >= 0) at = cands[bi].a - 5;
    else if (cands.length > 0) at = cands[cands.length - 1].a + cands[cands.length - 1].al + 5;
    return b.vert ? Qt.rect(r.x + 4, at - t / 2, r.width - 8, t) : Qt.rect(at - t / 2, r.y + 4, t, r.height - 8);
}

function badgeHit(rects, key, bar, mx, my, dx) {
    if (key === "") return false;
    for (var i = 0; i < rects.length; i++) {
        var r = rects[i];
        if (r.key !== key || r.bar !== bar) continue;
        return Math.abs(mx - (r.x + r.w + 1 + dx)) <= 11 && Math.abs(my - (r.y - 1)) <= 11;
    }
    return false;
}

function moveTarget(from, dist, edges, isFree) {
    var best = from;
    edges.forEach(function (e) { if ((e === from || isFree(e)) && dist[e] < dist[best]) best = e; });
    return best === from ? "" : best;
}
