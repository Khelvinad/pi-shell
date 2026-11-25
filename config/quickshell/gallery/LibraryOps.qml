import QtQuick
import Quickshell

Item {
    required property var gal

    function rescan() {
        if (gal.scanning) { gal.rescanDebounce.restart(); return; }
        gal.scanning = true;
        var acc = [];
        gal.call("scan", {}, function (ok, d) {
            gal.scanning = false;
            gal.scannedOnce = true;
            if (!ok) { gal.toast(d, true); return; }
            acc.sort(function (a, b) { return b.m - a.m; });
            gal.allItems = acc;
            gal.roots = d.roots || [];
            gal.specialDirs = d.special || ({});
            gal.hasFfmpeg = d.tools ? !!d.tools.ffmpeg : true;
            var dirs = {};
            for (var i = 0; i < acc.length; i++) dirs[acc[i].d] = true;
            gal.call("watch", { dirs: Object.keys(dirs).concat(gal.roots) });
        }, function (ev) {
            if (ev.event === "scan" && ev.items) acc = acc.concat(ev.items);
        });
        gal.loadTrash();
    }
    function loadTrash() {
        gal.call("trash_list", {}, function (ok, d) { if (ok) gal.trashItems = d.items || []; });
    }
    function savePrefs() {
        if (!gal.prefsLoaded) return;
        gal.call("prefs_save", { prefs: { filter: gal.filter, zoom: gal.zoom, extraRoots: gal.extraRoots } });
    }
    function videoThumb(it) {
        var t = gal.thumbs[it.p];
        if (t) return t;
        // requested outside the binding (call() writes properties and would create a loop)
        if (!gal._thumbReq[it.p]) {
            gal._thumbReq[it.p] = true;
            gal._thumbPending.push(it.p);
            Qt.callLater(gal._requestThumbs);
        }
        return null;
    }
    function _requestThumbs() {
        var l = gal._thumbPending;
        gal._thumbPending = [];
        for (var i = 0; i < l.length; i++) {
            (function (p) {
                gal.call("thumb", { path: p }, function (ok, d) {
                    gal._thumbAcc[p] = ok ? d : { path: "", dur: 0 };
                    gal.thumbFlush.restart();
                });
            })(l[i]);
        }
    }
    function trashItemsAct(items) {
        if (!items.length) return;
        gal.call("trash", { paths: items.map(function (e) { return e.p; }) }, function (ok, d) {
            if (!ok) { gal.toast(d, true); return; }
            if (d.errors && d.errors.length) gal.toast(d.errors[0], true);
            else gal.toast(items.length === 1 ? gal.tx("Movido a la papelera", "Moved to trash")
                                              : items.length + " " + gal.tx("elementos movidos a la papelera", "items moved to trash"));
            gal.removeLocal(items);
            gal.loadTrash();
        });
    }
    function restoreAct(items) {
        if (!items.length) return;
        gal.call("trash_restore", { ids: items.map(function (e) { return e.tid; }) }, function (ok, d) {
            if (!ok) { gal.toast(d, true); return; }
            gal.toast(gal.tx("Restaurado", "Restored"));
            gal.loadTrash();
            gal.rescan();
        });
    }
    function purgeAct(items) {
        var ids = items ? items.map(function (e) { return e.tid; }) : null;
        gal.confirm(items ? (items.length === 1 ? gal.tx("¿Eliminar definitivamente?", "Delete permanently?")
                                            : gal.tx("¿Eliminar %1 elementos definitivamente?", "Delete %1 items permanently?").arg(items.length))
                      : gal.tx("¿Vaciar la papelera?", "Empty the trash?"),
                gal.tx("No se puede deshacer.", "This can't be undone."),
                gal.tx("Eliminar", "Delete"),
                function () {
                    gal.call("trash_purge", ids ? { ids: ids } : {}, function (ok, d) {
                        if (!ok) { gal.toast(d, true); return; }
                        gal.toast(gal.tx("Eliminado", "Deleted"));
                        if (gal.viewing) gal.closeViewer();
                        gal.loadTrash();
                    });
                });
    }
    function removeLocal(items) {
        var gone = {};
        for (var i = 0; i < items.length; i++) gone[items[i].p] = true;
        gal.allItems = gal.allItems.filter(function (e) { return !gone[e.p]; });
        gal.clearSel();
    }
    function showInFolder(it) {
        var d = it.tid ? gal.dirOf(it.orig || it.p) : it.d;
        if (gal.gs && typeof gal.gs.openFileExplorer === "function") gal.gs.openFileExplorer(d);
        else Quickshell.execDetached(["xdg-open", d]);
    }
    function openExternal(it) { Quickshell.execDetached(["xdg-open", it.p]); }
    function copyImage(it) {
        gal.call("clip_image", { path: it.p }, function (ok, d) {
            gal.toast(ok ? gal.tx("Copiado al portapapeles", "Copied to clipboard") : d, !ok);
        });
    }
}
