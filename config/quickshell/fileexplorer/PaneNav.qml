import QtQuick

Item {
    required property var fm
    required property var pane

    function collectPaths(s) {
        if (pane.isTrash) s["trash://"] = 1;
        else if (pane.path) s[pane.path] = 1;
        if (pane.miller && pane.parentPath) s[pane.parentPath] = 1;
    }
    function pushHistory(path) {
        var h = pane.hist.slice(0, pane.histIdx + 1);
        h.push(path);
        if (h.length > 80) h = h.slice(h.length - 80);
        pane.hist = h;
        pane.histIdx = h.length - 1;
    }
    function resetForNewDir(path, opts) {
        if (!opts.noHist) pushHistory(path);
        pane.selMap = ({}); pane.selCount = 0; pane.selSize = 0; pane.selVer++;
        pane.cur = -1; pane.anchor = -1;
        if (!opts.keepQuery) { pane.query = ""; pane.deep = false; }
        pane.stopSearch();
    }
    function takePendingSelection(path, opts) {
        if (fm.pendingSel && fm.pendingSel.dir === path) {
            pane._selAfter = fm.pendingSel.paths;
            pane.focusAfter = fm.pendingSel.paths[0];
            fm.pendingSel = null;
        } else if (opts.focus) pane.focusAfter = opts.focus;
    }
    function applyListing(d, opts) {
        var changed = d.path !== pane.path;
        if (changed) resetForNewDir(d.path, opts);
        takePendingSelection(d.path, opts);
        pane.free = d.free;
        pane.total = d.total;
        pane.writable = d.writable;
        pane.path = d.path;
        pane.raw = d.items;
        if (changed) pane.loadParent();
    }
    function go(p, opts) {
        opts = opts || {};
        if (p === undefined || p === null) return;
        var tok = ++pane._tok;
        pane.loading = true;
        var cb = function (ok, d) {
            if (tok !== pane._tok) return;
            pane.loading = false;
            if (ok) { applyListing(d, opts); return; }
            fm.toast(d, true);
            if (pane.path === "" && p !== "") pane.go("");
        };
        if (p === "trash://") fm.call("trash_list", {}, cb);
        else fm.call("list", { path: p }, cb);
    }
    function back() {
        if (pane.histIdx <= 0) return;
        var from = pane.path;
        pane.histIdx--;
        pane.go(pane.hist[pane.histIdx], { noHist: true, focus: from });
    }
    function forward() {
        if (pane.histIdx >= pane.hist.length - 1) return;
        pane.histIdx++;
        pane.go(pane.hist[pane.histIdx], { noHist: true });
    }
    function openEntry(e) {
        if (!e) return;
        if (pane.isTrash) { fm.showDetails = true; return; }
        if (e.d) pane.go(e.p);
        else fm.openFile(e.p, e);
    }
    function openTargets() {
        var ts = pane.targets();
        if (!ts.length && pane.curItem) ts = [pane.curItem];
        if (!ts.length) return;
        if (ts.length === 1) { pane.openEntry(ts[0]); return; }
        if (pane.isTrash) return;
        var files = ts.filter(function (e) { return !e.d; });
        if (files.length) files.slice(0, 12).forEach(function (e) { fm.openFile(e.p, e); });
        else ts.slice(0, 8).forEach(function (e) { fm.openTab(e.p, false); });
    }
    function loadParent() {
        if (!pane.miller || !pane.parentPath) { if (pane.parentItems.length) pane.parentItems = []; return; }
        var pp = pane.parentPath;
        fm.call("list", { path: pp }, function (ok, d) {
            if (!ok || pane.parentPath !== pp) return;
            pane.parentItems = fm.visibleOnly(d.items).sort(fm.sorter(false));
            Qt.callLater(function () {
                for (var i = 0; i < pane.parentItems.length; i++)
                    if (pane.parentItems[i].p === pane.path) { pane.plist.positionViewAtIndex(i, ListView.Center); break; }
            });
        });
    }
    function loadPreview() {
        var e = pane.curItem;
        pane.peekText = "";
        pane.prevPath = e ? e.p : "";
        if (!e || pane.isTrash) { pane.prevItems = []; return; }
        if (e.d) {
            pane.prevLoading = true;
            var pp = e.p;
            fm.call("list", { path: pp }, function (ok, d) {
                if (pane.prevPath !== pp) return;
                pane.prevLoading = false;
                pane.prevItems = ok ? fm.visibleOnly(d.items).sort(fm.sorter(false)) : [];
            });
        } else {
            pane.prevItems = [];
            if (["image", "video", "audio", "archive", "pdf"].indexOf(e.c) < 0 && e.s > 0 && e.s < 8000000) {
                var fp = e.p;
                fm.call("peek", { path: fp }, function (ok, d) {
                    if (pane.prevPath !== fp) return;
                    pane.peekText = ok && !d.binary ? d.text : "";
                });
            }
        }
    }
}
