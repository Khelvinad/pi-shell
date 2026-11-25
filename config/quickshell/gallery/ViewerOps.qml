import QtQuick

Item {
    required property var gal

    function openViewer(list, i) {
        gal.viewList = list;
        gal.viewIndex = i;
        gal.resetZoom();
        gal.viewChrome = true;
    }
    function closeViewer() {
        gal.viewPlayer.stop();
        gal.viewIndex = -1;
        gal.viewList = [];
        gal.keyCatcher.forceActiveFocus();
    }
    function viewStep(d) {
        if (!gal.viewing) return;
        var n = gal.viewIndex + d;
        if (n < 0 || n >= gal.viewList.length) return;
        gal.viewIndex = n;
        gal.resetZoom();
    }
    function viewTrashCurrent() {
        if (!gal.viewItem) return;
        var it = gal.viewItem, l = gal.viewList.slice(), i = gal.viewIndex;
        if (it.tid) { gal.purgeAct([it]); return; }
        gal.trashItemsAct([it]);
        l.splice(i, 1);
        gal.viewList = l;
        if (!l.length) { gal.closeViewer(); return; }
        gal.viewIndex = Math.min(i, l.length - 1);
        gal.resetZoom();
    }
    function onEscape() {
        if (gal.dlgOpen) { gal.dlgOpen = false; return; }
        if (gal.saveMenu) { gal.saveMenu = false; return; }
        if (gal.filterMenu) { gal.filterMenu = false; return; }
        if (gal.foldersOpen) { gal.foldersOpen = false; return; }
        if (gal.imgEdit) { if (gal.ieEditingText) gal.ieEditingText = false; else gal.closeImageEditor(); return; }
        if (gal.vidEdit) { gal.closeVideoEditor(); return; }
        if (gal.viewing) { gal.closeViewer(); return; }
        if (gal.selecting) { gal.clearSel(); return; }
        if (gal.page === "albums" && gal.album) { gal.album = null; return; }
    }
    function toggleSel(p) {
        var m = Object.assign({}, gal.selMap);
        if (m[p]) delete m[p]; else m[p] = true;
        gal.selMap = m;
        gal.selCount = Object.keys(m).length;
    }
    function selectAll() {
        var m = {}, l = gal.currentList;
        for (var i = 0; i < l.length; i++) m[l[i].p] = true;
        gal.selMap = m;
        gal.selCount = l.length;
    }
    function selItems() {
        var out = [], l = gal.currentList;
        for (var i = 0; i < l.length; i++) if (gal.selMap[l[i].p]) out.push(l[i]);
        return out;
    }
}
