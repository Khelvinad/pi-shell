import QtQuick

Item {
    required property var fm

    function refreshPlaces() {
        fm.call("places", {}, function (ok, d) { if (ok) _applyPlaces(d); });
    }
    function _applyPlaces(d) {
        {
            var first = fm.home === "";
            fm.home = d.home;
            fm.places = d.places;
            fm.devices = d.devices;
            fm.bookmarks = d.bookmarks || [];
            fm.trashCount = d.trashCount;
            fm.tools = d.tools || {};
            var m = {};
            for (var i = 0; i < d.places.length; i++) m[d.places[i].p] = d.places[i].icon;
            fm.placeIcons = m;
            if (first) fm.treeInit();
        }
    }
    function addFavorite(p) {
        if (!p || p === "trash://" || fm.isFavorite(p)) return;
        fm.favorites = fm.favorites.concat([{ n: fm.baseName(p), p: p }]);
        fm.toast(fm.tx("Añadido a favoritos: ", "Added to favorites: ") + fm.baseName(p));
    }
    function treeInit() {
        if (fm.treeModel.count || !fm.home) return;
        fm.treeModel.append({ p: fm.home, n: fm.tx("Carpeta personal", "Home"), depth: 0, open: false, sub: true, icon: "home" });
        fm.treeModel.append({ p: "/", n: fm.tx("Sistema de archivos", "File system"), depth: 0, open: false, sub: true, icon: "hard_drive" });
    }
    function treeToggle(i) {
        var it = fm.treeModel.get(i);
        var d = it.depth, p = it.p;
        if (it.open) {
            var j = i + 1;
            while (j < fm.treeModel.count && fm.treeModel.get(j).depth > d) j++;
            if (j > i + 1) fm.treeModel.remove(i + 1, j - i - 1);
            fm.treeModel.setProperty(i, "open", false);
            return;
        }
        fm.treeModel.setProperty(i, "open", true);
        fm.call("list", { path: p, dirsOnly: true }, function (ok, data) {
            var idx = -1;
            for (var k = 0; k < fm.treeModel.count; k++) {
                var t = fm.treeModel.get(k);
                if (t.p === p && t.depth === d) { idx = k; break; }
            }
            if (idx < 0 || !fm.treeModel.get(idx).open) return;
            if (!ok) { fm.treeModel.setProperty(idx, "open", false); fm.toast(data, true); return; }
            var ds = fm.visibleOnly(data.items).sort(fm.nameSorter).slice(0, 400);
            if (!ds.length) fm.treeModel.setProperty(idx, "sub", false);
            for (var q = 0; q < ds.length; q++)
                fm.treeModel.insert(idx + 1 + q, { p: ds[q].p, n: ds[q].n, depth: d + 1, open: false, sub: !!ds[q].sub,
                                                icon: fm.placeIcons[ds[q].p] || "folder" });
        });
    }
    function takeExternalPath() {
        if (!fm.gs || fm.gs.fileExplorerPath === undefined || fm.inst !== 0) return;
        var p = fm.gs.fileExplorerPath;
        if (!p) return;
        fm.gs.fileExplorerPath = "";
        fm.takeExternalSelect(p);
        if (fm.tabsModel.count === 0) fm.openTab(p);
        else fm.openTab(p);
    }
    function openTab(path, focus) {
        fm.tabsModel.append({ uid: ++fm._uid, startPath: path || "", title: "…", icon: "folder" });
        if (focus !== false) fm.curTab = fm.tabsModel.count - 1;
    }
    function closeTab(i) {
        if (i < 0 || i >= fm.tabsModel.count) return;
        if (fm.tabsModel.count <= 1) { fm.closeWin(); return; }
        if (i < fm.curTab || (i === fm.curTab && i === fm.tabsModel.count - 1)) fm.curTab = fm.curTab - 1;
        fm.tabsModel.remove(i);
        fm.updateWatch();
        Qt.callLater(fm.refocus);
    }
    function cycleTab(d) {
        if (fm.tabsModel.count < 2) return;
        fm.curTab = (fm.curTab + d + fm.tabsModel.count) % fm.tabsModel.count;
        Qt.callLater(fm.refocus);
    }
    function _jobEvent(o) {
        var row = { jid: o.id, kind: o.kind || "", label: o.label || "", done: o.done || 0, total: o.total || 0, cur: o.cur || "" };
        var i = fm._jobIndex(o.id);
        if (i < 0) fm.jobsModel.append(row); else fm.jobsModel.set(i, row);
    }
    function jobVerb(k) {
        var m = { copy: fm.tx("Copiando", "Copying"), move: fm.tx("Moviendo", "Moving"), "delete": fm.tx("Eliminando", "Deleting"),
                  compress: fm.tx("Comprimiendo", "Compressing"), extract: fm.tx("Extrayendo", "Extracting") };
        return m[k] || k;
    }
}
