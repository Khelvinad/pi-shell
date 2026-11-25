import QtQuick
import "FieldIndex.js" as FieldIndex

// Culled cells: visible ones built now, a prefetch ring one per frame, leavers return shapes to the pool
Item {
    id: view
    property var fld: null
    property var live: ({})
    property var pending: []
    property int pendingCount: 0
    property string lastSig: ""

    function bucketKey(i, j) { return FieldIndex.wrap(i, fld.layerData.wrapX || 0) + "," + FieldIndex.wrap(j, fld.layerData.wrapY || 0); }
    function spawn(i, j, shown) {
        var g = fld.geo[bucketKey(i, j)];
        if (!g) return;
        live[i + "," + j] = slots.place(i, j, fld.cell, g, shown);
    }
    function drop(k) {
        slots.free(live[k]);
        delete live[k];
    }
    function update() {
        if (!fld || !fld.index || width <= 0) return;
        var c = fld.cell, m = fld.index.margin, si = FieldIndex.span(fld.ox, width, c, m), sj = FieldIndex.span(fld.oy, height, c, m);
        var sig = si + "," + sj;
        if (sig === lastSig) return;
        lastSig = sig;
        var keep = {}, queue = [], shown = 0, n = 0;
        for (var i = si[0] - 1; i <= si[1] + 1; i++) {
            for (var j = sj[0] - 1; j <= sj[1] + 1; j++) {
                if (!fld.geo[bucketKey(i, j)]) continue;
                var wk = i + "," + j, inView = i >= si[0] && i <= si[1] && j >= sj[0] && j <= sj[1];
                keep[wk] = true;
                if (inView) shown++;
                if (live[wk]) slots.show(live[wk], inView);
                else if (inView) spawn(i, j, true);
                else queue.push([i, j]);
            }
        }
        for (var k in live) if (!keep[k]) drop(k); else n++;
        pending = queue; pendingCount = queue.length;
        fld.liveCells = n; fld.shownCells = shown; fld.liveSlots = slots.used;
    }
    function pump() {
        while (pending.length) {
            var p = pending.shift();
            if (!live[p[0] + "," + p[1]]) { spawn(p[0], p[1], false); fld.liveCells++; break; }
        }
        pendingCount = pending.length;
    }

    Item {
        x: view.fld ? view.fld.ox : 0; y: view.fld ? view.fld.oy : 0
        SceneSlots { id: slots; passes: view.fld ? view.fld.layerData.passes.length : 1; tracker: view.fld ? view.fld.host : null }
    }
    FrameAnimation { running: view.pendingCount > 0; onTriggered: view.pump() }
    Connections {
        target: view.fld
        function onOxChanged() { view.update(); }
        function onOyChanged() { view.update(); }
        function onGeoVersionChanged() { view.lastSig = ""; view.update(); }
    }
    onWidthChanged: { lastSig = ""; update(); }
    onHeightChanged: { lastSig = ""; update(); }
    Component.onCompleted: update()
}
