import QtQuick
import QtQuick.Window

MouseArea {
    id: ba
    readonly property var fm: Window.window
    property var owner: null
    property var view: null
    property int mode: 0
    property real rowH: 30
    property point p0: Qt.point(0, 0)
    property bool banding: false
    property var base: ({})
    parent: view ? view.contentItem : null
    z: -1
    x: 0
    y: 0
    width: view ? view.width : 0
    height: view ? Math.max(view.height, view.contentHeight) : 0
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    preventStealing: true
    onPressed: (m) => {
        owner.activate();
        if (m.button === Qt.RightButton) {
            owner.clearSel();
            var g = ba.mapToItem(null, m.x, m.y);
            fm.bgMenu(owner, g.x, g.y);
            return;
        }
        var ctrl = (m.modifiers & Qt.ControlModifier) !== 0;
        base = ctrl ? Object.assign({}, owner.selMap) : ({});
        if (!ctrl) owner.clearSel();
        p0 = Qt.point(m.x, m.y);
        band.x = m.x; band.y = m.y; band.width = 0; band.height = 0;
        banding = true;
    }
    onPositionChanged: (m) => {
        if (!banding) return;
        var x1 = Math.min(p0.x, m.x), x2 = Math.max(p0.x, m.x);
        var y1 = Math.max(0, Math.min(p0.y, m.y)), y2 = Math.max(p0.y, m.y);
        band.x = x1; band.y = y1; band.width = x2 - x1; band.height = y2 - y1;
        var sel = Object.assign({}, base);
        var its = owner.items, n = its.length, i, r;
        if (mode === 0) {
            var cw = view.cellWidth, ch = view.cellHeight;
            var cols = Math.max(1, Math.floor(view.width / cw));
            var r0 = Math.floor(y1 / ch), r1 = Math.floor(y2 / ch);
            for (r = r0; r <= r1; r++)
                for (var c = 0; c < cols; c++) {
                    i = r * cols + c;
                    if (i >= n) break;
                    if (c * cw + cw < x1 || c * cw > x2) continue;
                    sel[its[i].p] = true;
                }
        } else {
            var a0 = Math.floor(y1 / rowH), a1 = Math.min(n - 1, Math.floor(y2 / rowH));
            for (i = Math.max(0, a0); i <= a1; i++) sel[its[i].p] = true;
        }
        owner.setSel(sel);
        // auto-scroll only when the pointer leaves the view
        var vy = m.y - view.contentY;
        if (vy > view.height) fm.scrollBy(view, Math.min(40, (vy - view.height) / 2 + 6));
        else if (vy < 0) fm.scrollBy(view, -Math.min(40, -vy / 2 + 6));
    }
    onReleased: banding = false
    onCanceled: banding = false
    Rectangle {
        id: band
        visible: ba.banding && (width > 3 || height > 3)
        radius: fm.rc(6)
        color: fm.ga(fm.cPrimary, 0.14)
        border.width: 1
        border.color: fm.ga(fm.cPrimary, 0.55)
    }
}
