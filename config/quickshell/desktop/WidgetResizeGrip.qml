import QtQuick
import ".."

// Resize grip for an editor widget proxy: a corner or a whole edge, with a generous hit area
MouseArea {
    id: grip
    required property Item proxy
    property bool isRight: true
    property bool isBottom: true
    property string only: ""
    readonly property bool corner: only === ""
    hoverEnabled: true
    preventStealing: true
    cursorShape: only === "h" ? Qt.SizeHorCursor : only === "v" ? Qt.SizeVerCursor
               : (isRight === isBottom ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor)
    property point startG: Qt.point(0, 0)
    property var start: null
    property var alloyBefore: null
    function gpos(m) { return grip.mapToItem(previewBox, m.x, m.y); }
    onPressed: (m) => {
        alloyBefore = desktopWidgetLayer.alloyWidgetSnapshot();
        var it = proxy.modelData.item;
        startG = gpos(m);
        start = { x: it.x, y: it.y, w: it.width, h: it.height, scale: 1 };
        desktopResizeOverlay.resizingEdge = !(isRight && isBottom && corner);
    }
    onPositionChanged: (m) => {
        if (!pressed || !start) return;
        var g = gpos(m), k = desktopWidgetLayer.editPreviewScale;
        desktopWidgetLayer.resizer.apply(proxy.modelData.type, proxy.modelData.item, isRight, isBottom, start,
            only === "v" ? 0 : (g.x - startG.x) / k, only === "h" ? 0 : (g.y - startG.y) / k, only);
    }
    onReleased: {
        desktopResizeOverlay.resizingEdge = false;
        desktopWidgetLayer.resizer.finish(proxy.modelData.type, proxy.modelData.item);
        desktopWidgetLayer.alloyRecordWidgetChange(alloyBefore);
    }
    onCanceled: {
        desktopResizeOverlay.resizingEdge = false;
        desktopWidgetLayer.placement.clear();
        if (alloyBefore) desktopWidgetLayer.alloyApplyWidgetSnapshot(alloyBefore);
    }

    Rectangle {
        anchors.centerIn: parent
        readonly property bool show: grip.proxy.showHandles || grip.containsMouse || grip.pressed
        width: grip.corner ? 16 : (grip.only === "h" ? 6 : 28)
        height: grip.corner ? 16 : (grip.only === "v" ? 6 : 28)
        radius: grip.corner ? m3.cWidget(5) : 3
        color: pal.primary
        border.width: grip.corner ? 1.5 : 0
        border.color: "white"
        visible: show
        scale: grip.containsMouse || grip.pressed ? 1.25 : 1
        Behavior on scale { NumberAnimation { duration: 120 } }
    }
}
