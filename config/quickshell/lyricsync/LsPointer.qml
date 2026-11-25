import QtQuick

Item {
    required property var ls

    function hitLyr(x) {
        var tolPx = ls.px(6), t = ls.x2t(x);
        for (var i = 0; i < ls.blocks.length; i++) {
            var b = ls.blocks[i], xs = ls.t2x(ls.bStart(b)), xe = ls.t2x(b.end);
            if (x < xs - tolPx || x > xe + tolPx) continue;
            var nx = ls.blocks[i + 1], pv = ls.blocks[i - 1];
            var nearNext = nx && ls.t2x(ls.bStart(nx)) - xe < ls.px(14);
            var nearPrev = pv && xs - ls.t2x(pv.end) < ls.px(14);
            var wide = xe - xs > ls.px(16);
            if (Math.abs(x - xe) <= tolPx && (!nearNext || x <= xe + 1) && (wide || x > (xs + xe) / 2)) return { kind: "trimR", i: i };
            if (Math.abs(x - xs) <= tolPx && (!nearPrev || x >= xs - 1)) return { kind: "trimL", i: i };
            for (var k = 1; k < b.lines.length; k++) if (Math.abs(x - ls.t2x(b.lines[k].t)) <= ls.px(4)) return { kind: "div", i: i, k: k };
            if (x >= xs && x <= xe) {
                var kk = 0;
                for (k = 0; k < b.lines.length; k++) if (b.lines[k].t <= t) kk = k;
                return { kind: "body", i: i, k: kk };
            }
        }
        return { kind: "none", i: -1 };
    }
    function lyrCursor(h, pressedNow) {
        if (ls.tool === "razor") return Qt.SplitHCursor;
        if (h.kind === "trimL" || h.kind === "trimR" || h.kind === "div") return Qt.SizeHorCursor;
        if (h.kind === "body") return pressedNow ? Qt.ClosedHandCursor : Qt.OpenHandCursor;
        return Qt.ArrowCursor;
    }
    function lyrPress(m, item) {
        ls.forceActiveFocus();
        ls.shiftHeld = !!(m.modifiers & Qt.ShiftModifier);
        var h = ls.hitLyr(m.x), t = ls.x2t(m.x);
        var ctrl = !!(m.modifiers & Qt.ControlModifier), alt = !!(m.modifiers & Qt.AltModifier);
        if (m.button === Qt.RightButton) {
            if (h.i >= 0) { if (!ls.isSel(ls.blocks[h.i].id)) ls.selectOnly(ls.blocks[h.i].id); if (h.k !== undefined) ls.setFocus(ls.blocks[h.i].id, h.k); }
            var g = item.mapToItem(null, m.x, m.y);
            ls.lyrMenu(h, t, g.x, g.y);
            ls.dragSt = null;
            return;
        }
        if (ls.tool === "razor") {
            if (h.i >= 0) ls.splitAtTime(ls.snapTime(t));
            ls.dragSt = null;
            return;
        }
        ls.dragSt = { kind: h.kind, i: h.i, k: h.k, x0: m.x, sx: ls.scrollX, base: ls.clone(ls.blocks), before: ls.stateStr(), moved: false, alt: alt || ls.stretchMode, shift: ls.shiftHeld, all: ctrl };
        if (ctrl && h.i >= 0 && h.kind !== "body") { ls.dragSt.kind = "body"; h.kind = "body"; if (h.k === undefined) h.k = 0; }
        if (h.kind === "body") {
            var b = ls.blocks[h.i];
            if (ctrl) { ls.dragSt.kind = "move"; ls.dragSt.set = ls.allSet(); ls.dragSt.prevSel = Object.assign({}, ls.sel); ls.selectAll(); }
            else if (ls.shiftHeld) { ls.toggleSel(b.id); ls.dragSt.kind = "none"; }
            else { if (!ls.isSel(b.id)) ls.selectOnly(b.id); ls.dragSt.kind = "move"; ls.dragSt.set = ls.selSet(); }
            ls.setFocus(b.id, h.k);
            ls.dragSt.grab = b.id;
        } else if (h.kind === "trimL" || h.kind === "trimR" || h.kind === "div") {
            if (!ls.isSel(ls.blocks[h.i].id)) ls.selectOnly(ls.blocks[h.i].id);
            ls.setFocus(ls.blocks[h.i].id, h.kind === "trimR" ? ls.blocks[h.i].lines.length - 1 : (h.kind === "div" ? h.k : 0));
        } else {
            if (!ls.shiftHeld) ls.clearSel();
            ls.dragSt.kind = "scrub";
            ls.scrubbing = true;
            ls.seek(t);
        }
    }
    function snapped(t, lo, hi) {
        var v = ls.clamp(t, lo, hi);
        return ls.clamp(v + ls.snapDelta([v], ls.snapPoints(null)), lo, hi);
    }
    function dragMove(D, nb, dt) {
        var gb = null;
        for (var q = 0; q < nb.length; q++) if (nb[q].id === D.grab) gb = nb[q];
        var d0 = ls.moveClamp(nb, D.set, dt);
        if (gb) {
            var sd = ls.snapDelta([ls.bStart(gb) + d0, gb.end + d0], ls.snapPoints(D.set));
            if (sd !== 0) d0 = ls.moveClamp(nb, D.set, d0 + sd);
        }
        ls.applyMove(nb, D.set, d0);
        D.dt = d0;
    }
    function dragTrimL(D, nb, b, dt) {
        var pv = nb[D.i - 1];
        var lo = pv ? ls.bLast(pv) + 0.1 : 0;
        if (D.alt) {
            var E = b.end, S0 = ls.bStart(b), n = b.lines.length;
            var kf = (E - snapped(S0 + dt, lo, E - 0.12 * n)) / (E - S0);
            b.lines.forEach(function (l) { l.t = E - (E - l.t) * kf; });
        } else {
            var hi = (b.lines.length > 1 ? b.lines[1].t : b.end) - 0.1;
            b.lines[0].t = snapped(ls.bStart(b) + dt, lo, hi);
        }
        if (pv && pv.end > ls.bStart(b)) pv.end = ls.bStart(b);
    }
    function dragTrimR(D, nb, b, dt) {
        var nx = nb[D.i + 1];
        var hiR = nx ? ls.bStart(nx) : (ls.dur > 0 ? ls.dur : b.end + 60);
        if (D.alt) {
            var S = ls.bStart(b), E0 = b.end;
            var ne = snapped(E0 + dt, S + (E0 - S) * 0.2, hiR);
            var kr = (ne - S) / (E0 - S);
            b.lines.forEach(function (l) { l.t = S + (l.t - S) * kr; });
            b.end = ne;
        } else b.end = snapped(b.end + dt, ls.bLast(b) + 0.1, hiR);
        b.fixedEnd = true;
    }
    function dragDivider(D, b, dt) {
        var k = D.k;
        b.lines[k].t = snapped(b.lines[k].t + dt, b.lines[k - 1].t + 0.1, ls.lineEnd(b, k) - 0.1);
    }
    function applyDrag(D, nb, dt) {
        var b = nb[D.i];
        if (D.kind === "move") dragMove(D, nb, dt);
        else if (D.kind === "trimL") dragTrimL(D, nb, b, dt);
        else if (D.kind === "trimR") dragTrimR(D, nb, b, dt);
        else if (D.kind === "div") dragDivider(D, b, dt);
        else return false;
        return true;
    }
    function lyrMove(m) {
        var D = ls.dragSt;
        if (!D) return;
        ls.shiftHeld = !!(m.modifiers & Qt.ShiftModifier);
        if (D.kind === "scrub") { ls.seek(ls.x2t(m.x)); ls.edgeScroll(m.x); return; }
        var dx = m.x - D.x0;
        if (!D.moved && Math.abs(dx) < 3) return;
        D.moved = true;
        if (!D.grip) ls.edgeScroll(m.x);
        var dt = D.grip ? dx / ls.pps : (dx + ls.scrollX - D.sx) / ls.pps;
        var nb = ls.clone(D.base);
        if (applyDrag(D, nb, dt)) ls.blocks = ls.normBlocks(nb);
    }
    function lyrRelease() {
        var D = ls.dragSt;
        ls.dragSt = null;
        ls.scrubbing = false;
        ls.snapGuide = -1;
        if (!D) return;
        if (D.prevSel) { ls.sel = D.prevSel; ls.selRev++; ls.fixSel(); }
        if (D.moved && D.kind !== "scrub" && D.kind !== "none") {
            ls.pushUndo(D.before);
            ls.ver = ++ls.verSeq;
        } else if (!D.moved && D.kind === "move" && D.i >= 0) {
            // click without dragging: the playhead jumps to the start of that line
            var F = ls.focusLine();
            if (F) ls.seek(F.l.t);
            if (!D.shift && !D.all && F) ls.selectOnly(F.b.id);
        }
    }
    function lyrMenu(h, t, gx, gy) {
        var m = [];
        var b = h.i >= 0 ? ls.blocks[h.i] : null;
        if (b) {
            m.push({ icon: "content_cut", label: ls.tx("Dividir el bloque aquí", "Split block here"), key: "S", disabled: b.lines.length < 2, fn: function () { ls.splitAtTime(t); } });
            m.push({ icon: "join", label: ls.tx("Unir con el siguiente", "Join with next"), key: "J", disabled: h.i >= ls.blocks.length - 1, fn: function () { ls.selectOnly(b.id); ls.joinBlocks(); } });
            m.push({ sep: true });
            m.push({ icon: "my_location", label: ls.tx("Esta línea empieza en el cursor (y lo siguiente)", "This line starts at playhead (and the rest)"), key: "T", fn: function () { ls.markHere(true); } });
            m.push({ icon: "edit", label: ls.tx("Editar texto", "Edit text"), key: "Intro", fn: function () { ls.lineText.input.forceActiveFocus(); } });
            m.push({ icon: "add", label: ls.tx("Insertar línea en el cursor", "Insert line at playhead"), key: "N", fn: function () { ls.addLineAt(ls.playT); } });
            m.push({ sep: true });
            m.push({ icon: "remove", label: ls.tx("Borrar esta línea", "Delete this line"), fn: function () { ls.deleteFocusLine(); } });
            m.push({ icon: "delete", label: ls.tx("Borrar bloque", "Delete block"), key: "Supr", danger: true, fn: function () { ls.selectOnly(b.id); ls.deleteSel(); } });
        } else {
            m.push({ icon: "add", label: ls.tx("Línea nueva aquí", "New line here"), fn: function () { ls.addLineAt(t); } });
        }
        m.push({ sep: true });
        m.push({ icon: "select_all", label: ls.tx("Seleccionar toda la letra", "Select all lyrics"), key: "Ctrl+A", fn: function () { ls.selectAll(); } });
        ls.mp.openMenu(m, gx, gy);
    }
    function hitAud(x) {
        var tol = ls.px(6);
        if (!ls.segs.length) return { kind: "none" };
        for (var j = 1; j < ls.segs.length; j++) if (Math.abs(x - ls.t2x(ls.segs[j].s)) <= tol) return { kind: "bound", j: j };
        if (Math.abs(x - ls.t2x(0)) <= tol && ls.segs[0].on) return { kind: "edgeL" };
        if (Math.abs(x - ls.t2x(ls.dur)) <= tol && ls.segs[ls.segs.length - 1].on) return { kind: "edgeR" };
        var t = ls.x2t(x);
        if (t < 0 || t > ls.dur) return { kind: "none" };
        return { kind: "body", i: ls.segIndexAt(t) };
    }
    function audPress(m, item) {
        ls.forceActiveFocus();
        ls.shiftHeld = !!(m.modifiers & Qt.ShiftModifier);
        var h = ls.hitAud(m.x), t = ls.x2t(m.x);
        if (m.button === Qt.RightButton) {
            var g = item.mapToItem(null, m.x, m.y);
            var i = h.kind === "body" ? h.i : ls.segIndexAt(ls.clamp(t, 0, ls.dur));
            ls.selSeg = i; ls.clearSelKeepSeg();
            ls.audMenu(i, t, g.x, g.y);
            ls.dragSt = null;
            return;
        }
        if (ls.tool === "razor") { ls.cutAudioAt(ls.snapTime(t)); ls.dragSt = null; return; }
        var base = ls.clone(ls.segs);
        var D = { kind: h.kind, x0: m.x, before: ls.stateStr(), moved: false, sx: ls.scrollX };
        if (h.kind === "edgeL") { base.unshift({ s: 0, e: 0, on: false }); D.kind = "bound"; D.j = 1; }
        else if (h.kind === "edgeR") { base.push({ s: ls.dur, e: ls.dur, on: false }); D.kind = "bound"; D.j = base.length - 1; }
        else if (h.kind === "bound") D.j = h.j;
        D.base = base;
        if (h.kind === "body") {
            ls.selSeg = h.i; ls.clearSelKeepSeg();
            D.kind = "scrub"; ls.scrubbing = true; ls.seek(t);
        } else if (h.kind === "none") { D.kind = "scrub"; ls.scrubbing = true; ls.seek(ls.clamp(t, 0, ls.dur)); }
        ls.dragSt = D;
    }
    function audMove(m) {
        var D = ls.dragSt;
        if (!D) return;
        ls.shiftHeld = !!(m.modifiers & Qt.ShiftModifier);
        if (D.kind === "scrub") { ls.seek(ls.clamp(ls.x2t(m.x), 0, ls.dur)); ls.edgeScroll(m.x); return; }
        if (D.kind !== "bound") return;
        var dx = m.x - D.x0;
        if (!D.moved && Math.abs(dx) < 3) return;
        D.moved = true;
        ls.edgeScroll(m.x);
        var ns = ls.clone(D.base), j = D.j;
        var t = (m.x + ls.scrollX) / ls.pps;
        var lo = ns[j - 1].s + (ns[j - 1].on || j - 1 > 0 ? 0.05 : 0), hi = ns[j].e - (ns[j].on || j < ns.length - 1 ? 0.05 : 0);
        t = ls.clamp(t, lo, hi);
        t += ls.snapDelta([t], ls.snapPoints(null));
        t = ls.clamp(t, lo, hi);
        ns[j - 1].e = t; ns[j].s = t;
        ls.segs = ns;
    }
    function audRelease() {
        var D = ls.dragSt;
        ls.dragSt = null; ls.scrubbing = false; ls.snapGuide = -1;
        if (!D) return;
        if (D.kind === "bound") {
            if (D.moved) { ls.segs = ls.normSegs(ls.segs); ls.pushUndo(D.before); ls.ver = ++ls.verSeq; }
            else ls.segs = ls.normSegs(JSON.parse(D.before).s);
        }
    }
    function audMenu(i, t, gx, gy) {
        var g = ls.segs[i];
        var m = [];
        m.push({ icon: "content_cut", label: ls.tx("Cortar el audio aquí", "Cut audio here"), key: "X", fn: function () { ls.cutAudioAt(t); } });
        if (g) m.push({ icon: g.on ? "remove_circle" : "restore", label: g.on ? ls.tx("Quitar este tramo", "Remove this part") : ls.tx("Recuperar este tramo", "Restore this part"), key: "Supr", danger: g.on, fn: function () { ls.toggleSeg(i); } });
        m.push({ sep: true });
        m.push({ icon: "restart_alt", label: ls.tx("Deshacer todos los recortes del audio", "Undo all audio trims"), disabled: !ls.audioCut && ls.segs.length < 2, fn: function () { ls.restoreAudio(); } });
        ls.mp.openMenu(m, gx, gy);
    }
}
