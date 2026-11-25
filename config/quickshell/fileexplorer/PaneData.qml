import QtQuick

Item {
    required property var fm
    required property var pane

    function dateLimit() {
        if (pane.fDate === "any") return 0;
        var now = Date.now() / 1000, d0 = new Date();
        d0.setHours(0, 0, 0, 0);
        return pane.fDate === "today" ? d0.getTime() / 1000 : pane.fDate === "week" ? now - 7 * 86400
             : pane.fDate === "month" ? now - 30 * 86400 : now - 365 * 86400;
    }
    function sizeRange() {
        var MB = 1048576;
        return ({ tiny: [0, MB], mid: [MB, 100 * MB], big: [100 * MB, 1024 * MB], huge: [1024 * MB, -1] })[pane.fSize] || [0, -1];
    }
    function typeOk(e) {
        if (pane.fType === "all") return true;
        if (pane.fType === "dir") return e.d;
        if (pane.fType === "doc") return e.c === "doc" || e.c === "pdf";
        return e.c === pane.fType;
    }
    function passes(e, f) {
        if (f.q) {
            var nl = e.n.toLowerCase();
            if (f.rx ? !f.rx.test(nl) : nl.indexOf(f.q) < 0) return false;
        }
        if (!typeOk(e)) return false;
        if (!fm.pickPasses(e)) return false;
        if (f.dl && (pane.isTrash ? (e.del || e.m) : e.m) < f.dl) return false;
        if (pane.fSize === "any") return true;
        return !e.d && e.s >= f.size[0] && (f.size[1] < 0 || e.s < f.size[1]);
    }
    function filtered(src) {
        var q = pane.deepActive ? "" : pane.query.trim().toLowerCase();
        var f = { q: q, rx: (q && /[*?\[]/.test(q)) ? fm.globRx(q) : null, dl: dateLimit(), size: sizeRange() };
        var out = [], bc = 0;
        for (var i = 0; i < src.length; i++) {
            if (!fm.showHidden && src[i].h) continue;
            bc++;
            if (passes(src[i], f)) out.push(src[i]);
        }
        out.sort(fm.sorter(pane.isTrash));
        return { items: out, base: bc };
    }
    function focusIndex(out, target, samePath) {
        if (target) for (var j = 0; j < out.length; j++) if (out[j].p === target) return j;
        return (samePath && out.length) ? Math.min(Math.max(pane.cur, 0), out.length - 1) : (out.length && pane.miller ? 0 : -1);
    }
    function nextSelection(samePath) {
        if (!pane._selAfter.length) return samePath ? pane.selMap : {};
        var m = {};
        for (var j = 0; j < pane._selAfter.length; j++) m[pane._selAfter[j]] = true;
        pane._selAfter = [];
        return m;
    }
    function restoreScroll(keepScroll, y0) {
        Qt.callLater(function () {
            var ff = pane.activeFlick();
            if (keepScroll && ff) {
                var maxY = Math.max(ff.originY, ff.originY + ff.contentHeight - ff.height);
                ff.contentY = Math.max(ff.originY, Math.min(maxY, y0));
            } else if (!keepScroll) {
                if (ff) ff.contentY = ff.originY;
                pane.ensureVisible(pane.cur);
            }
        });
    }
    function compute() {
        var r = filtered(pane.deepActive ? pane.found : pane.raw);
        var samePath = pane._lastPath === pane.path;
        pane._lastPath = pane.path;
        var f = pane.activeFlick();
        var y0 = f ? f.contentY : 0;
        var keep = pane.curItem ? pane.curItem.p : "";
        var target = pane.focusAfter || (samePath ? keep : "");
        pane.focusAfter = "";
        pane.baseCount = r.base;
        pane.items = r.items;
        var ni = focusIndex(r.items, target, samePath);
        pane.setSel(nextSelection(samePath));
        pane.cur = ni;
        if (ni >= 0 && pane.anchor < 0) pane.anchor = ni;
        restoreScroll(samePath && target === keep, y0);
    }
    function startSearch() {
        pane.stopSearch();
        var q = pane.query.trim();
        if (!pane.deep || !q || pane.isTrash) return;
        pane.found = [];
        pane.scanned = 0;
        pane.truncated = false;
        pane.searching = true;
        var acc = [];
        var myId = -1;
        myId = fm.call("search", { root: pane.path, query: q, hidden: fm.showHidden, limit: 5000 }, function (ok, d) {
            if (pane.searchId !== myId) return;
            pane.searching = false;
            if (ok) { pane.truncated = d.truncated; if (d.scanned) pane.scanned = d.scanned; }
        }, function (ev) {
            if (pane.searchId !== myId) return;
            acc = acc.concat(ev.items);
            pane.found = acc;
            pane.scanned = ev.scanned;
        });
        pane.searchId = myId;
    }
    function stopSearch() {
        if (pane.searching && pane.searchId > 0) fm.cancel(pane.searchId);
        pane.searching = false;
        pane.searchId = -1;
        if (pane.found.length) pane.found = [];
    }
}
