import QtQuick
import QtQuick.Window

Item {
    id: cb
    readonly property var gal: Window.window
    property real vx: 0
    property real vy: 0
    property real vw: 1
    property real vh: 1
    property real srcW: 1
    property real srcH: 1
    property var  rect: ({ x: 0, y: 0, w: 1, h: 1 })
    property real ratio: 0
    property bool active: true
    signal edited(var r)
    signal begin()
    readonly property real k: vw / Math.max(1, srcW)
    readonly property real rx: vx + rect.x * k
    readonly property real ry: vy + rect.y * k
    readonly property real rw: rect.w * k
    readonly property real rh: rect.h * k
    readonly property color dimCol: Qt.rgba(0, 0, 0, active ? 0.55 : 0.35)

    function setRect(nx, ny, nw, nh) {
        var minS = 16;
        nw = Math.max(minS, Math.min(srcW, nw));
        nh = Math.max(minS, Math.min(srcH, nh));
        nx = Math.max(0, Math.min(srcW - nw, nx));
        ny = Math.max(0, Math.min(srcH - nh, ny));
        edited({ x: nx, y: ny, w: nw, h: nh });
    }

    Rectangle { x: cb.vx; y: cb.vy; width: cb.vw; height: cb.ry - cb.vy; color: cb.dimCol }
    Rectangle { x: cb.vx; y: cb.ry + cb.rh; width: cb.vw; height: cb.vy + cb.vh - cb.ry - cb.rh; color: cb.dimCol }
    Rectangle { x: cb.vx; y: cb.ry; width: cb.rx - cb.vx; height: cb.rh; color: cb.dimCol }
    Rectangle { x: cb.rx + cb.rw; y: cb.ry; width: cb.vx + cb.vw - cb.rx - cb.rw; height: cb.rh; color: cb.dimCol }
    Rectangle {
        x: cb.rx; y: cb.ry; width: cb.rw; height: cb.rh
        color: "transparent"
        border.width: 2
        border.color: "white"
        visible: cb.active
        Repeater {
            model: 2
            delegate: Item {
                required property int index
                Rectangle { x: (index + 1) * cb.rw / 3; y: 0; width: 1; height: cb.rh; color: Qt.rgba(1, 1, 1, 0.45) }
                Rectangle { x: 0; y: (index + 1) * cb.rh / 3; width: cb.rw; height: 1; color: Qt.rgba(1, 1, 1, 0.45) }
            }
        }
    }
    MouseArea {
        x: cb.rx; y: cb.ry; width: cb.rw; height: cb.rh
        enabled: cb.active
        cursorShape: Qt.SizeAllCursor
        property real sx: 0
        property real sy: 0
        property var r0: null
        onPressed: (m) => { cb.begin(); var g = mapToItem(cb, m.x, m.y); sx = g.x; sy = g.y; r0 = cb.rect; }
        onPositionChanged: (m) => {
            if (!pressed || !r0) return;
            var g = mapToItem(cb, m.x, m.y);
            cb.setRect(r0.x + (g.x - sx) / cb.k, r0.y + (g.y - sy) / cb.k, r0.w, r0.h);
        }
    }
    Repeater {
        model: ["tl", "tr", "bl", "br", "t", "b", "l", "r"]
        delegate: Item {
            id: hd
            required property string modelData
            readonly property bool edge: modelData.length === 1
            readonly property bool onL: modelData.indexOf("l") >= 0
            readonly property bool onR: modelData.indexOf("r") >= 0
            readonly property bool onT: modelData.indexOf("t") >= 0
            readonly property bool onB: modelData.indexOf("b") >= 0
            visible: cb.active && !(edge && cb.ratio > 0)
            width: gal.px(28); height: gal.px(28)
            x: (onL ? cb.rx : (onR ? cb.rx + cb.rw : cb.rx + cb.rw / 2)) - width / 2
            y: (onT ? cb.ry : (onB ? cb.ry + cb.rh : cb.ry + cb.rh / 2)) - height / 2
            Rectangle {
                anchors.centerIn: parent
                width: hd.edge ? ((hd.onT || hd.onB) ? gal.px(26) : gal.px(6)) : gal.px(16)
                height: hd.edge ? ((hd.onL || hd.onR) ? gal.px(26) : gal.px(6)) : gal.px(16)
                radius: gal.rc(Math.min(width, height) / 2)
                color: "white"
                border.width: 1
                border.color: Qt.rgba(0, 0, 0, 0.3)
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: hd.edge ? ((hd.onL || hd.onR) ? Qt.SizeHorCursor : Qt.SizeVerCursor)
                           : (((hd.onT && hd.onL) || (hd.onB && hd.onR)) ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor)
                property real sx: 0
                property real sy: 0
                property var r0: null
                onPressed: (m) => { cb.begin(); var g = mapToItem(cb, m.x, m.y); sx = g.x; sy = g.y; r0 = cb.rect; }
                onPositionChanged: (m) => {
                    if (!pressed || !r0) return;
                    var g = mapToItem(cb, m.x, m.y);
                    var dx = (g.x - sx) / cb.k, dy = (g.y - sy) / cb.k;
                    var x0 = r0.x, y0 = r0.y, x1 = r0.x + r0.w, y1 = r0.y + r0.h;
                    if (hd.onL) x0 = Math.max(0, Math.min(x1 - 16, x0 + dx));
                    if (hd.onR) x1 = Math.min(cb.srcW, Math.max(x0 + 16, x1 + dx));
                    if (hd.onT) y0 = Math.max(0, Math.min(y1 - 16, y0 + dy));
                    if (hd.onB) y1 = Math.min(cb.srcH, Math.max(y0 + 16, y1 + dy));
                    if (cb.ratio > 0) {
                        var w = x1 - x0, h = w / cb.ratio;
                        if (hd.onT) { y0 = y1 - h; if (y0 < 0) { y0 = 0; h = y1; w = h * cb.ratio; if (hd.onL) x0 = x1 - w; else x1 = x0 + w; } }
                        else { y1 = y0 + h; if (y1 > cb.srcH) { y1 = cb.srcH; h = y1 - y0; w = h * cb.ratio; if (hd.onL) x0 = x1 - w; else x1 = x0 + w; } }
                    }
                    cb.edited({ x: x0, y: y0, w: x1 - x0, h: y1 - y0 });
                }
            }
        }
    }
}
