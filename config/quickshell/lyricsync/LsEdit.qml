import QtQuick

Item {
    required property var ls

    function nudge(dt, all) {
        var set = all ? ls.allSet() : (ls.selSet() || ls.allSet());
        if (!ls.blocks.length) return;
        ls.edit(function (nb) {
            var d = ls.moveClamp(nb, set, dt);
            if (Math.abs(d) < 1e-4) return false;
            ls.applyMove(nb, set, d);
        });
    }
    function setLineTime(id, k, t, ripple) {
        return ls.edit(function (nb) {
            var i = -1;
            for (var q = 0; q < nb.length; q++) if (nb[q].id === id) i = q;
            if (i < 0) return false;
            var b = nb[i], old = b.lines[k].t;
            var lo = k > 0 ? b.lines[k - 1].t + 0.1 : (i > 0 ? ls.bLast(nb[i - 1]) + 0.1 : 0);
            if (ripple) {
                var lastAll = ls.bLast(nb[nb.length - 1]);
                var dt = ls.clamp(t - old, lo - old, Math.max(0, ls.dur > 0 ? ls.dur - 0.05 - lastAll : Infinity));
                if (Math.abs(dt) < 1e-4) return false;
                for (var j = k; j < b.lines.length; j++) b.lines[j].t += dt;
                b.end += dt;
                for (q = i + 1; q < nb.length; q++) { nb[q].lines.forEach(function (l) { l.t += dt; }); nb[q].end += dt; }
                if (k === 0 && i > 0 && nb[i - 1].end > b.lines[0].t) nb[i - 1].end = b.lines[0].t;
            } else {
                var hi = k + 1 < b.lines.length ? b.lines[k + 1].t - 0.1 : (nb[i + 1] ? ls.bStart(nb[i + 1]) - 0.15 : (ls.dur > 0 ? ls.dur - 0.1 : t));
                var nt = ls.clamp(t, lo, Math.max(lo, hi));
                if (Math.abs(nt - old) < 1e-4) return false;
                b.lines[k].t = nt;
                if (k === b.lines.length - 1 && b.end < nt + 0.1) b.end = nt + Math.min(2, (nb[i + 1] ? ls.bStart(nb[i + 1]) : nt + 2) - nt);
                if (k === 0 && i > 0 && nb[i - 1].end > nt) nb[i - 1].end = nt;
            }
        });
    }
    function markHere(ripple) {
        var F = ls.focusLine();
        if (!F) {
            var best = -1, bd = 1e9;
            for (var i = 0; i < ls.flat.length; i++) { var d = Math.abs(ls.flat[i].t - ls.playT); if (d < bd) { bd = d; best = i; } }
            if (best < 0) return;
            ls.setFocus(ls.flat[best].b, ls.flat[best].k);
            F = ls.focusLine();
        }
        var t = Math.max(0, ls.playT - (ls.playing ? 0.12 : 0));
        var id = F.b.id, k = F.k;
        if (ls.setLineTime(id, k, t, ripple)) {
            ls.snapGuide = -1;
            ls.stepFocus(1);
            ls.selectOnly(ls.focB);
        }
    }
    function splitBlock(id, k) {
        return ls.edit(function (nb) {
            for (var i = 0; i < nb.length; i++) if (nb[i].id === id) break;
            var b = nb[i];
            if (!b || k < 1 || k >= b.lines.length) return false;
            var nbk = { id: nextId++, lines: b.lines.slice(k), end: b.end, fixedEnd: b.fixedEnd };
            b.lines = b.lines.slice(0, k);
            b.end = nbk.lines[0].t; b.fixedEnd = false;
            nb.splice(i + 1, 0, nbk);
        });
    }
    function splitAtTime(t) {
        for (var i = 0; i < ls.blocks.length; i++) {
            var b = ls.blocks[i];
            if (t < ls.bStart(b) - 0.05 || t > b.end + 0.05) continue;
            if (b.lines.length < 2) { ls.mp.toast(ls.tx("Ese bloque tiene una sola línea: usa «Partir texto» para dividir la línea", "That block has a single line: use “Split text” to split the line"), true); return; }
            var best = 1, bd = 1e9;
            for (var k = 1; k < b.lines.length; k++) { var d = Math.abs(b.lines[k].t - t); if (d < bd) { bd = d; best = k; } }
            ls.splitBlock(b.id, best);
            return;
        }
        ls.mp.toast(ls.tx("No hay ningún bloque de letra en el cursor", "No lyric block at the playhead"), true);
    }
    function joinBlocks() {
        var ids = [];
        for (var k in ls.sel) ids.push(Number(k));
        var idx = ids.map(ls.idxOf).filter(function (i) { return i >= 0; }).sort(function (a, b) { return a - b; });
        if (!idx.length) { var F = ls.focusLine(); if (F) idx = [F.bi]; }
        if (!idx.length) return;
        var a = idx[0], z = idx.length > 1 ? idx[idx.length - 1] : idx[0] + 1;
        if (z >= ls.blocks.length) { ls.mp.toast(ls.tx("No hay un bloque siguiente con el que unir", "No next block to join with"), true); return; }
        var keepId = ls.blocks[a].id;
        ls.edit(function (nb) {
            var m = nb[a];
            for (var i = a + 1; i <= z; i++) { m.lines = m.lines.concat(nb[i].lines); m.end = nb[i].end; m.fixedEnd = nb[i].fixedEnd; }
            nb.splice(a + 1, z - a);
        });
        ls.selectOnly(keepId);
    }
    function addLineAt(t) {
        var newId = -1, newK = 0;
        var ok = ls.edit(function (nb) {
            for (var i = 0; i < nb.length; i++) {
                var b = nb[i];
                if (t >= ls.bStart(b) - 0.05 && t <= b.end) {
                    for (var k = 0; k < b.lines.length; k++) if (Math.abs(b.lines[k].t - t) < 0.1) return false;
                    b.lines.push({ t: Math.max(t, 0), s: "…" });
                    b.lines.sort(function (x, y) { return x.t - y.t; });
                    newId = b.id;
                    for (k = 0; k < b.lines.length; k++) if (b.lines[k].t === Math.max(t, 0)) newK = k;
                    return;
                }
            }
            var nx = null;
            for (i = 0; i < nb.length; i++) if (ls.bStart(nb[i]) > t) { nx = nb[i]; break; }
            var e = Math.min(nx ? ls.bStart(nx) : (ls.dur > 0 ? ls.dur : t + 3), t + 3);
            if (e - t < 0.15) return false;
            var nbk = { id: nextId++, lines: [{ t: t, s: "…" }], end: e, fixedEnd: false };
            nb.push(nbk);
            newId = nbk.id; newK = 0;
        });
        if (!ok) { ls.mp.toast(ls.tx("Ya hay una línea en ese punto", "There's already a line there"), true); return; }
        ls.selectOnly(newId);
        ls.setFocus(newId, newK);
        Qt.callLater(function () { ls.lineText.input.forceActiveFocus(); ls.lineText.input.selectAll(); });
    }
    function deleteSel() {
        if (ls.selSeg >= 0) { ls.toggleSeg(ls.selSeg); return; }
        var set = ls.selSet();
        if (!set) { ls.deleteFocusLine(); return; }
        ls.edit(function (nb) {
            for (var i = nb.length - 1; i >= 0; i--) if (set[nb[i].id]) nb.splice(i, 1);
        });
        ls.clearSel();
    }
    function deleteFocusLine() {
        var F = ls.focusLine(); if (!F) return;
        var id = F.b.id, k = F.k;
        ls.edit(function (nb) {
            for (var i = 0; i < nb.length; i++) if (nb[i].id === id) {
                nb[i].lines.splice(k, 1);
                if (!nb[i].lines.length) nb.splice(i, 1);
                return;
            }
            return false;
        });
    }
    function splitLineText(pos) {
        var F = ls.focusLine(); if (!F) return;
        var s = F.l.s, a = s.substring(0, pos).trim(), b = s.substring(pos).trim();
        if (!a || !b) { ls.mp.toast(ls.tx("Pon el cursor del texto donde quieras partir la línea", "Put the text cursor where you want to split the line"), true); return; }
        var id = F.b.id, k = F.k;
        var t0 = F.l.t, t1 = ls.lineEnd(F.b, k), mid = t0 + Math.max(0.1, (t1 - t0) / 2);
        if (t1 - t0 < 0.25) { ls.mp.toast(ls.tx("La línea es demasiado corta para partirla", "The line is too short to split"), true); return; }
        ls.edit(function (nb) {
            for (var i = 0; i < nb.length; i++) if (nb[i].id === id) {
                nb[i].lines[k].s = a;
                nb[i].lines.splice(k + 1, 0, { t: mid, s: b });
                return;
            }
            return false;
        });
        ls.setFocus(id, k + 1);
    }
    function setLineText(text) {
        var F = ls.focusLine(); if (!F) return;
        var key = F.b.id + ":" + F.k + ":" + ls.focRev;
        if (key !== ls._textUndoKey) { ls.pushUndo(ls.stateStr()); ls._textUndoKey = key; }
        var nb = ls.clone(ls.blocks);
        nb[F.bi].lines[F.k].s = text;
        ls.blocks = nb;
        ls.ver = ++ls.verSeq;
    }
    function replaceLyrics(text, label) {
        var go = function () {
            ls.pushUndo(ls.stateStr());
            ls.loadText(text, true);
            ls.ver = ++ls.verSeq;
            ls.mp.toast(label);
        };
        go();
    }
    function cutAudioAt(t) {
        if (ls.waveErr) { ls.mp.toast(ls.tx("Para cortar el audio hace falta ffmpeg", "Cutting audio needs ffmpeg"), true); return; }
        ls.edit(function (nb, ns) {
            for (var i = 0; i < ns.length; i++) {
                var g = ns[i];
                if (t > g.s + 0.05 && t < g.e - 0.05) {
                    ns.splice(i, 1, { s: g.s, e: t, on: g.on }, { s: t, e: g.e, on: g.on });
                    return;
                }
            }
            return false;
        });
    }
    function toggleSeg(i) {
        if (i < 0 || i >= ls.segs.length) return;
        var on = !ls.segs[i].on;
        if (!on) {
            var others = 0;
            for (var j = 0; j < ls.segs.length; j++) if (j !== i && ls.segs[j].on) others++;
            if (!others) { ls.mp.toast(ls.tx("No puedes quitar todo el audio", "You can't remove all the audio"), true); return; }
        }
        var mid = (ls.segs[i].s + ls.segs[i].e) / 2;
        ls.edit(function (nb, ns) { ns[i].on = on; });
        ls.selSeg = ls.segIndexAt(mid);
    }
    function restoreAudio() {
        ls.edit(function (nb, ns) {
            if (ns.length === 1 && ns[0].on) return false;
            ns.splice(0, ns.length, { s: 0, e: ls.dur, on: true });
        });
        ls.selSeg = -1;
    }
    function buildBlocks(items, multi) {
        var lines = items.filter(function (x) { return !x.brk; });
        var sorted = true;
        for (var i = 1; i < lines.length; i++) if (lines[i].t < lines[i - 1].t) { sorted = false; break; }
        var ordered = (multi || !sorted) ? lines.slice().sort(function (a, b) { return a.t - b.t; }) : items;
        var gaps = [];
        var txtLines = lines.filter(function (x) { return x.s !== ""; }).sort(function (a, b) { return a.t - b.t; });
        for (i = 1; i < txtLines.length; i++) { var g = txtLines[i].t - txtLines[i - 1].t; if (g > 0.05) gaps.push(g); }
        var med = ls.median(gaps) || 3;
        var typ = ls.clamp(med * 1.1, 1.5, 6);
        var hasBreaks = ordered.some(function (x) { return x.brk || x.s === ""; })
                        && ordered.some(function (x) { return !x.brk && x.s !== ""; });
        var out = [], cur = null;
        function closeB(endT) {
            if (cur && cur.lines.length) { cur.end = endT; cur.fixedEnd = endT !== null; out.push(cur); }
            cur = null;
        }
        for (i = 0; i < ordered.length; i++) {
            var it = ordered[i];
            if (it.brk) { closeB(null); continue; }
            if (it.s === "") {
                if (cur) closeB(it.t);
                else if (out.length && out[out.length - 1].end === null && it.t > ls.bLast(out[out.length - 1])) { out[out.length - 1].end = it.t; out[out.length - 1].fixedEnd = true; }
                continue;
            }
            if (cur && !hasBreaks && it.t - ls.bLast(cur) > Math.max(4.5, med * 2.2)) closeB(null);
            if (!cur) cur = { id: nextId++, lines: [], end: null, fixedEnd: false };
            cur.lines.push({ t: it.t, s: it.s });
        }
        closeB(null);
        for (i = 0; i < out.length; i++) {
            var b = out[i], nx = out[i + 1] ? ls.bStart(out[i + 1]) : Math.max(ls.dur, ls.bLast(b) + typ);
            if (b.end === null || b.end > nx) { b.end = Math.min(nx, ls.bLast(b) + typ); b.fixedEnd = false; }
            if (b.end < ls.bLast(b) + 0.05) b.end = ls.bLast(b) + 0.05;
        }
        if (!hasBreaks) out = ls.splitBig(out);
        return out;
    }
    function splitBig(list) {
        var out = [], again = true;
        while (again) {
            again = false; out = [];
            for (var i = 0; i < list.length; i++) {
                var b = list[i], n = b.lines.length;
                if (n <= 8) { out.push(b); continue; }
                var best = -1, bestScore = -1;
                for (var k = 2; k <= n - 2; k++) {
                    var g = b.lines[k].t - b.lines[k - 1].t;
                    var score = g * (1 - Math.abs(k - n / 2) / n * 0.8);
                    if (score > bestScore) { bestScore = score; best = k; }
                }
                out.push({ id: b.id, lines: b.lines.slice(0, best), end: b.lines[best].t, fixedEnd: false });
                out.push({ id: nextId++, lines: b.lines.slice(best), end: b.end, fixedEnd: b.fixedEnd });
                again = true;
            }
            list = out;
        }
        return out;
    }
    function buildPlain(rows) {
        while (rows.length && !rows[0]) rows.shift();
        while (rows.length && !rows[rows.length - 1]) rows.pop();
        var paras = [[]];
        rows.forEach(function (r) { if (r) paras[paras.length - 1].push(r); else if (paras[paras.length - 1].length) paras.push([]); });
        paras = paras.filter(function (p) { return p.length; });
        var n = 0; paras.forEach(function (p) { n += p.length; });
        var D = ls.dur > 0 ? ls.dur : Math.max(60, n * 3);
        var t0 = D * 0.06, step = (D * 0.92 - t0) / Math.max(1, n), t = t0, out = [];
        paras.forEach(function (p) {
            var b = { id: nextId++, lines: [], end: 0, fixedEnd: false };
            p.forEach(function (s) { b.lines.push({ t: t, s: s }); t += step; });
            b.end = t - step * 0.15;
            out.push(b);
        });
        return out;
    }
}
