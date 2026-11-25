import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// One extra bar on a screen edge: start/center/end module groups scaled to its thickness
Item {
    id: extraBar
    property string edge: "bottom"
    readonly property var cfg: globalState.extraBarAt(edge)
    readonly property bool active: cfg !== null
    readonly property string extraBarEdge: active ? edge : ""
    readonly property bool vert: edge === "left" || edge === "right"
    readonly property real thick: active ? cfg.size : 0
    readonly property real k: globalState.barContentScale(Math.max(globalState.barSizeMin, thick))
    readonly property real startInset: barEdges.cornerInset(edge, vert ? "top" : "left")
    readonly property real endInset: barEdges.cornerInset(edge, vert ? "bottom" : "right")
    readonly property bool autoHide: active && !!cfg.autoHide && !globalState.desktopEditMode
    property bool sensorHover: false
    readonly property bool holdOpen: barHover.hovered || sensorHover || hideDelay.running
        || (barEdges.bulgeEdge === edge && unifiedFrame.bulgeDepth > 0.5) || desktopEmptyContextMenu.open
    property real reveal: (!autoHide || holdOpen) ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
    readonly property real shift: (1 - reveal) * thick
    function setSensor(h) { sensorHover = h; if (!h) hideDelay.restart(); }
    onShiftChanged: Qt.callLater(function () { if (unifiedFrame.mask) unifiedFrame.mask.changed(); })
    Timer { id: hideDelay; interval: 450 }
    readonly property real len: Math.max(0, (vert ? parent.height : parent.width) - startInset - endInset)
    readonly property string side: barEdges.frameSide(edge)
    readonly property bool covered: (side === "left" && unifiedFrame.ncSideLeftOpen) || (side === "right" && unifiedFrame.ncSideRightOpen)
    readonly property bool hovered: active && barHover.hovered
    readonly property real pad: 14
    readonly property bool pills: active && cfg.style === "pills"
    readonly property real pillThickU: globalState.pillThickU(thick)
    readonly property real pillPadU: globalState.pillPadU(thick)
    readonly property real gapU: globalState.pillSpacing(thick, pills)
    visible: active && opacity > 0.01 && reveal > 0.01
    enabled: active && !covered
    opacity: covered ? 0 : 1
    Behavior on opacity { M3NumberAnim {} }
    x: vert ? (edge === "left" ? -shift : parent.width - thick + shift) : startInset
    y: vert ? startInset : (edge === "top" ? -shift : parent.height - thick + shift)
    width: vert ? thick : len
    height: vert ? len : thick

    function moduleItems() { return barModulesMgr.items(); }
    ExtraBarModules { id: barModulesMgr; bar: extraBar }
    function groupFor(zone) { return zone === "start" ? gStart : (zone === "center" ? gCenter : gEnd); }

    HoverHandler {
        id: barHover
        onHoveredChanged: if (!hovered) { topBarContent.closeSoon(); hideDelay.restart(); }
    }
    MouseArea {
        id: barRightClick
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.RightButton
        onPressed: (mouse) => {
            if (globalState.lockScreenActive || globalState.desktopEditMode) return;
            var p = barRightClick.mapToItem(null, mouse.x, mouse.y);
            desktopEmptyContextMenu.openAt(p.x, p.y);
        }
    }

    Item {
        id: host
        width: extraBar.width / extraBar.k
        height: extraBar.height / extraBar.k
        scale: extraBar.k
        transformOrigin: Item.TopLeft

        GridLayout {
            id: gStart
            property string barEdge: extraBar.edge
            readonly property bool pillsOn: extraBar.pills
            readonly property bool pillsVert: extraBar.vert
            readonly property real pillThick: extraBar.pillThickU
            readonly property real pillPad: extraBar.pillPadU
            readonly property real contentK: extraBar.k
            rows: extraBar.vert ? -1 : 1; columns: extraBar.vert ? 1 : -1
            rowSpacing: extraBar.gapU; columnSpacing: extraBar.gapU
            x: extraBar.vert ? (parent.width - width) / 2 : extraBar.pad
            y: extraBar.vert ? extraBar.pad : (parent.height - height) / 2
        }
        GridLayout {
            id: gCenter
            property string barEdge: extraBar.edge
            readonly property bool pillsOn: extraBar.pills
            readonly property bool pillsVert: extraBar.vert
            readonly property real pillThick: extraBar.pillThickU
            readonly property real pillPad: extraBar.pillPadU
            readonly property real contentK: extraBar.k
            rows: extraBar.vert ? -1 : 1; columns: extraBar.vert ? 1 : -1
            rowSpacing: extraBar.gapU; columnSpacing: extraBar.gapU
            x: (parent.width - width) / 2
            y: (parent.height - height) / 2
        }
        GridLayout {
            id: gEnd
            property string barEdge: extraBar.edge
            readonly property bool pillsOn: extraBar.pills
            readonly property bool pillsVert: extraBar.vert
            readonly property real pillThick: extraBar.pillThickU
            readonly property real pillPad: extraBar.pillPadU
            readonly property real contentK: extraBar.k
            rows: extraBar.vert ? -1 : 1; columns: extraBar.vert ? 1 : -1
            rowSpacing: extraBar.gapU; columnSpacing: extraBar.gapU
            x: extraBar.vert ? (parent.width - width) / 2 : parent.width - extraBar.pad - width
            y: extraBar.vert ? parent.height - extraBar.pad - height : (parent.height - height) / 2
        }
    }
}
