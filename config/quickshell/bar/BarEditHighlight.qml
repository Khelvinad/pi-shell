import QtQuick
import ".."
import "../ui"

// Edit-mode drawings on the bars: drop zones, module outlines and the frame of the bar being edited
Item {
    id: barHighlight

    Repeater {
        id: barEditZoneRepeater
        model: 12
        property color _c: pal.primary
        Rectangle {
            required property int index
            readonly property var zr: barEditOverlay.zoneRects[index] || null
            readonly property bool hot: zr !== null && barEditOverlay.dropTarget !== null
                && barEditOverlay.dropTarget.bar === zr.bar && barEditOverlay.dropTarget.zone === zr.zone
            visible: zr !== null && (barEditOverlay.dragKey !== "" || zr.bar === barEditOverlay.barIdOfEdit)
            x: zr ? zr.r.x : 0; y: zr ? zr.r.y : 0
            width: zr ? zr.r.width : 0; height: zr ? zr.r.height : 0
            Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
            Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
            Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
            radius: m3.cBar(12)
            color: ga(barEditZoneRepeater._c, hot ? 0.14 : 0.04)
            border.width: 1
            border.color: ga(barEditZoneRepeater._c, hot ? 0.6 : 0.22)
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
        }
    }

    Repeater {
        id: barEditModuleRepeater
        model: 56
        property color _c: pal.primary
        Rectangle {
            required property int index
            readonly property var modelData: barEditOverlay.rects[index] || ({ key: "", x: 0, y: 0, w: 0, h: 0 })
            visible: index < barEditOverlay.rects.length
            x: modelData.x - 3; y: modelData.y - 3
            width: modelData.w + 6; height: modelData.h + 6
            radius: m3.cBar(10)
            property bool isDragged: barEditOverlay.dragKey === modelData.key && barEditOverlay.dragBar === modelData.bar
            property bool isHover: barEditOverlay.hoverKey === modelData.key && barEditOverlay.hoverBarOfKey === modelData.bar && barEditOverlay.dragKey === ""
            color: isDragged ? "transparent" : ga(barEditModuleRepeater._c, isHover ? 0.16 : 0.07)
            border.width: 1.5
            border.color: ga(barEditModuleRepeater._c, isHover || isDragged ? 0.9 : 0.5)
            Rectangle {
                visible: parent.isHover && globalState.configurableModules.indexOf(parent.modelData.key) !== -1
                width: 18; height: 18; radius: 9
                x: parent.width - 33; y: -7
                color: barEditOverlay.configHot ? pal.primary : pal.surfaceVar
                border.width: 1
                border.color: ga(pal.primary, 0.8)
                Text { anchors.centerIn: parent; text: "\ue8b8"; font.family: "Material Symbols Rounded"; font.pixelSize: 12; color: barEditOverlay.configHot ? pal.colorOnPrimary : pal.primary }
            }
            Rectangle {
                visible: parent.isHover
                width: 18; height: 18; radius: 9
                x: parent.width - 11; y: -7
                color: barEditOverlay.removeHot ? pal.error : pal.surfaceVar
                border.width: 1
                border.color: ga(pal.error, 0.8)
                Text { anchors.centerIn: parent; text: "\ue5cd"; font.family: "Material Symbols Rounded"; font.pixelSize: 13; color: barEditOverlay.removeHot ? pal.colorOnPrimary : pal.error }
            }
        }
    }

    Repeater {
        model: 4
        Item {
            id: hl
            required property int index
            readonly property var bar: barEditOverlay.bars[index] || null
            readonly property string edge: bar ? barEditOverlay.barEdgeOf(bar) : ""
            readonly property bool selected: bar !== null && edge === barEditOverlay.editEdge
            readonly property bool hovered: bar !== null && barEditOverlay.hoverBar === edge && !selected
            readonly property real pad: (bar && bar.bar === "" && !unifiedFrame.barVertical) ? 4 : -3
            visible: bar !== null
            opacity: edge !== "" && edge === globalState.barMoveFrom ? 0.35 : 1
            x: bar ? bar.rect.x - pad : 0
            y: bar ? bar.rect.y - pad : 0
            width: bar ? bar.rect.width + pad * 2 : 0
            height: bar ? bar.rect.height + pad * 2 : 0

            Rectangle {
                anchors.fill: parent
                radius: m3.cBar(14)
                color: hl.selected ? ga(pal.primary, 0.08) : "transparent"
                border.width: hl.selected ? 2.5 : 1.5
                border.color: ga(pal.primary, hl.selected ? 1 : (hl.hovered ? 0.6 : 0.28))
                Behavior on border.color { M3ColorAnim { ms: m3.durFast } }
            }
        }
    }

    Rectangle {
        readonly property var c: barEditOverlay.caret
        visible: c !== null && barEditOverlay.dragKey !== ""
        x: c ? c.x : 0; y: c ? c.y : 0
        width: c ? c.width : 0; height: c ? c.height : 0
        radius: 2
        color: pal.primary
    }

    Rectangle {
        readonly property string e: barEditOverlay.resizeEdge !== "" ? barEditOverlay.resizeEdge : barEditOverlay.hoverResizeEdge
        readonly property real s: e !== "" ? barEdges.edgeSize(e) : 0
        readonly property bool vert: e === "left" || e === "right"
        visible: e !== ""
        x: e === "left" ? s - 3 : e === "right" ? barHighlight.width - s - 1 : 0
        y: e === "top" ? s - 3 : e === "bottom" ? barHighlight.height - s - 1 : 0
        width: vert ? 4 : barHighlight.width
        height: vert ? barHighlight.height : 4
        radius: 2
        color: pal.primary
        opacity: barEditOverlay.resizeEdge !== "" ? 1 : 0.7
    }
}
