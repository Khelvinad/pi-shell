import QtQuick
import ".."
import "../ui"

// Free edges while a bar is moved: where it would land; click or drop to move it there
Item {
    id: moveInd
    anchors.fill: parent
    readonly property string from: globalState.barMoveFrom !== "" ? globalState.barMoveFrom : globalState.barEditEdge
    readonly property bool active: globalState.barMoveFrom !== "" || (globalState.barPickPosition && globalState.barEditEdge !== "")
    readonly property real k: unifiedFrame.zoomK
    readonly property real thick: Math.max(24, barSizeAt(from)) * k
    visible: active

    MouseArea {
        anchors.fill: parent
        enabled: globalState.barPickPosition
        onClicked: globalState.barPickPosition = false
    }

    Repeater {
        model: globalState.barEdgeKeys
        Item {
            id: slot
            required property string modelData
            readonly property bool vert: modelData === "left" || modelData === "right"
            readonly property bool free: globalState.barEdgeFree(modelData)
            readonly property bool hot: globalState.barMoveTarget === modelData || slotMa.containsMouse || tileMa.containsMouse
            function pick() {
                var from = globalState.barEditEdge;
                globalState.barPickPosition = false;
                moveBar(from, modelData);
            }
            readonly property real a0: unifiedFrame.barEdges.edgeSize(vert ? "top" : "left") * moveInd.k
            readonly property real a1: unifiedFrame.barEdges.edgeSize(vert ? "bottom" : "right") * moveInd.k
            visible: moveInd.active && free
            x: vert ? (modelData === "left" ? 0 : moveInd.width - moveInd.thick) : a0
            y: vert ? a0 : (modelData === "top" ? 0 : moveInd.height - moveInd.thick)
            width: vert ? moveInd.thick : moveInd.width - a0 - a1
            height: vert ? moveInd.height - a0 - a1 : moveInd.thick

            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                radius: m3.cBar(14)
                color: ga(pal.primary, slot.hot ? 0.35 : 0.1)
                border.width: 2
                border.color: ga(pal.primary, slot.hot ? 1 : 0.45)
                Behavior on color { M3ColorAnim { ms: m3.durFast } }
            }
            Rectangle {
                width: 132; height: 108
                radius: m3.cWidget(24)
                x: slot.vert ? (slot.modelData === "left" ? slot.width + 16 : -width - 16) : (slot.width - width) / 2
                y: slot.vert ? (slot.height - height) / 2 : (slot.modelData === "top" ? slot.height + 16 : -height - 16)
                color: slot.hot ? pal.primary : containerDark(pal.secondaryCont)
                border.width: 2
                border.color: ga(pal.primary, 0.6)
                Behavior on color { M3ColorAnim { ms: m3.durFast } }
                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: ({ top: "", bottom: "", left: "", right: "" })[slot.modelData]
                        font.family: "Material Symbols Rounded"; font.pixelSize: 40
                        color: slot.hot ? pal.colorOnPrimary : pal.primary
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tr("bar_move_here")
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                        color: slot.hot ? pal.colorOnPrimary : pal.colorOnSurface
                    }
                }
                MouseArea {
                    id: tileMa
                    anchors.fill: parent
                    enabled: globalState.barPickPosition
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: slot.pick()
                }
            }
            MouseArea {
                id: slotMa
                anchors.fill: parent
                anchors.margins: -24
                enabled: globalState.barPickPosition
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: slot.pick()
            }
        }
    }
}
