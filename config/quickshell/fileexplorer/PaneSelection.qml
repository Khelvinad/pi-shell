import QtQuick

Item {
    required property var fm
    required property var pane

    function setSel(m) {
        var c = 0, sz = 0, clean = {};
        for (var i = 0; i < pane.items.length; i++) {
            var e = pane.items[i];
            if (m[e.p]) { clean[e.p] = true; c++; if (!e.d) sz += e.s; }
        }
        pane.selMap = clean;
        pane.selCount = c;
        pane.selSize = sz;
        pane.selVer++;
    }
    function selectOnly(i) {
        var m = {};
        if (i >= 0 && i < pane.items.length) m[pane.items[i].p] = true;
        pane.setSel(m);
        pane.cur = i;
        pane.anchor = i;
    }
    function toggleSel(i) {
        if (i < 0 || i >= pane.items.length) return;
        var m = Object.assign({}, pane.selMap);
        var p = pane.items[i].p;
        if (m[p]) delete m[p]; else m[p] = true;
        pane.setSel(m);
        pane.cur = i;
        pane.anchor = i;
    }
    function rangeSel(i, additive) {
        if (i < 0 || i >= pane.items.length) return;
        var a = pane.anchor < 0 ? i : Math.min(pane.anchor, pane.items.length - 1);
        var m = additive ? Object.assign({}, pane.selMap) : {};
        for (var k = Math.min(a, i); k <= Math.max(a, i); k++) m[pane.items[k].p] = true;
        pane.setSel(m);
        pane.cur = i;
    }
    function selectAll() {
        var m = {};
        for (var i = 0; i < pane.items.length; i++) m[pane.items[i].p] = true;
        pane.setSel(m);
    }
    function targets() {
        if (pane.selCount) {
            var r = [];
            for (var i = 0; i < pane.items.length; i++) if (pane.selMap[pane.items[i].p]) r.push(pane.items[i]);
            return r;
        }
        return (pane.miller && pane.curItem) ? [pane.curItem] : [];
    }
    function ensureVisible(i) {
        if (i < 0) return;
        var f = pane.activeFlick();
        if (f && i < f.count) f.positionViewAtIndex(i, ListView.Contain);
    }
    function moveTo(t, shift) {
        if (!pane.items.length) return;
        t = Math.max(0, Math.min(pane.items.length - 1, t));
        if (shift) { if (pane.anchor < 0) pane.anchor = pane.cur < 0 ? t : pane.cur; pane.rangeSel(t, false); }
        else if (pane.miller) pane.cur = t;
        else pane.selectOnly(t);
        pane.ensureVisible(t);
    }
    function moveBy(d, shift) {
        var n = pane.items.length;
        if (!n) return;
        var base = pane.cur < 0 ? (d > 0 ? -1 : n) : pane.cur;
        pane.moveTo(base + d, shift);
    }
    function pageStep() {
        var f = pane.activeFlick();
        var rowH = pane.miller ? fm.px(30) : (pane.view === "list" ? pane.listBox.rowH : pane.grid.cellHeight);
        var rows = Math.max(1, Math.floor(f.height / rowH) - 1);
        return rows * ((!pane.miller && pane.view !== "list") ? pane.grid.cols : 1);
    }
    function typeAhead(ch) {
        pane.typeBuf += ch.toLowerCase();
        pane.typeTimer.restart();
        var n = pane.items.length;
        if (!n) return;
        var start = pane.typeBuf.length === 1 ? pane.cur + 1 : Math.max(pane.cur, 0);
        for (var i = 0; i < n; i++) {
            var j = (start + i) % n;
            if (pane.items[j].n.toLowerCase().indexOf(pane.typeBuf) === 0) { pane.moveTo(j, false); return; }
        }
    }
}
