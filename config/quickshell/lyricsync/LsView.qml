import QtQuick

Item {
    required property var ls

    function reveal(t) {
        var x = ls.t2x(t);
        if (x < ls.px(30) || x > ls.viewW - ls.px(60)) ls.scrollX = ls.clampScroll(t * ls.pps - ls.viewW * 0.3);
    }
    function snapPoints(excl) {
        var pts = [ls.playT, 0, ls.dur];
        for (var i = 1; i < ls.segs.length; i++) pts.push(ls.segs[i].s);
        for (i = 0; i < ls.blocks.length; i++) {
            if (excl && excl[ls.blocks[i].id]) continue;
            pts.push(ls.bStart(ls.blocks[i]), ls.blocks[i].end);
        }
        return pts;
    }
    function snapDelta(cands, pts) {
        ls.snapGuide = -1;
        if (!ls.magnet || ls.shiftHeld) return 0;
        var thr = ls.px(8) / ls.pps, best = thr, d = 0, g = -1;
        for (var i = 0; i < cands.length; i++)
            for (var j = 0; j < pts.length; j++) {
                var dd = pts[j] - cands[i];
                if (Math.abs(dd) < best) { best = Math.abs(dd); d = dd; g = pts[j]; }
            }
        ls.snapGuide = g;
        return d;
    }
    function snapTime(t, excl) { return t + ls.snapDelta([t], ls.snapPoints(excl)); }
    function calcMinPps() { return ls.dur > 0 ? Math.max(0.5, (ls.viewW - ls.px(24)) / ls.dur) : 10; }
    function clampScroll(v) { return Math.max(0, Math.min(v, Math.max(0, ls.dur * ls.pps - ls.viewW + ls.px(40)))); }
    function fit() { ls.autoFit = true; ls.pps = ls.calcMinPps(); ls.scrollX = 0; }
    function initialView() {
        var m = ls.calcMinPps(), want = Math.max(m, ls.viewW / 40);
        if (want <= m * 1.1) { ls.fit(); return; }
        ls.autoFit = false;
        ls.pps = want;
        ls.scrollX = ls.clampScroll(ls.firstT > 2 ? (ls.firstT - 2) * ls.pps : 0);
    }
    function zoomAt(f, x) {
        ls.autoFit = false;
        var t = ls.x2t(x);
        ls.pps = ls.clamp(ls.pps * f, ls.calcMinPps(), ls.maxPps);
        ls.scrollX = ls.clampScroll(t * ls.pps - x);
    }
    function tick() {
        var t = ls._basePos + (Date.now() - ls._baseStamp) / 1000 * ls.rate;
        if (ls.dur > 0) t = Math.min(t, ls.dur);
        var i = ls.segIndexAt(t);
        if (ls.segs.length && !ls.segs[i].on) {
            var j = i; while (j < ls.segs.length && !ls.segs[j].on) j++;
            if (j >= ls.segs.length) {
                var le = 0; for (var q = 0; q < ls.segs.length; q++) if (ls.segs[q].on) le = ls.segs[q].e;
                ls.player.pause(); ls.seek(Math.max(0, le - 0.05)); return;
            }
            ls.seek(ls.segs[j].s);
            return;
        }
        ls.playT = t;
        if (ls.follow && !ls.lyrMa.pressed && !ls.audMa.pressed) {
            var x = ls.t2x(t);
            if (x > ls.viewW * 0.92 || x < 0) ls.scrollX = ls.clampScroll(t * ls.pps - ls.viewW * 0.12);
        }
    }
    function seek(t) {
        t = ls.clamp(t, 0, Math.max(0, ls.dur - 0.05));
        ls.player.position = Math.round(t * 1000);
        ls.playT = t; ls._basePos = t; ls._baseStamp = Date.now();
    }
    function togglePlay() {
        if (ls.playing) { ls.player.pause(); return; }
        if (ls.playT >= ls.dur - 0.1) ls.seek(0);
        var i = ls.segIndexAt(ls.playT);
        if (ls.segs.length && !ls.segs[i].on) {
            var j = i; while (j < ls.segs.length && !ls.segs[j].on) j++;
            if (j < ls.segs.length) ls.seek(ls.segs[j].s);
        }
        ls.player.play();
    }
    function cycleRate() { ls.rate = ls.rate === 1 ? 0.75 : ls.rate === 0.75 ? 0.5 : 1; }
    function edgeScroll(x) {
        var now = Date.now();
        if (now - ls._lastEdge < 30) return;
        var z = ls.px(28), v = 0;
        if (x < z) v = -(z - x);
        else if (x > ls.viewW - z) v = x - (ls.viewW - z);
        if (v !== 0) { ls.scrollX = ls.clampScroll(ls.scrollX + v * 0.6); ls._lastEdge = now; }
    }
    function wheel(w, x) {
        var ctrl = w.modifiers & Qt.ControlModifier;
        var dy = w.angleDelta.y, dx = w.angleDelta.x;
        if (ctrl) {
            if (dy !== 0) ls.zoomAt(Math.pow(1.0018, dy), x);
        } else {
            var d = 0;
            if (w.pixelDelta.x !== 0 || w.pixelDelta.y !== 0) d = -(Math.abs(w.pixelDelta.x) > Math.abs(w.pixelDelta.y) ? w.pixelDelta.x : w.pixelDelta.y) * 1.5;
            else d = -(Math.abs(dx) > Math.abs(dy) ? dx : dy) / 120 * ls.px(90);
            ls.scrollX = ls.clampScroll(ls.scrollX + d);
        }
        w.accepted = true;
    }
}
