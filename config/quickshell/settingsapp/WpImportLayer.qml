import QtQuick
import ".."
import "../ui"
import "../settings"
import "../panels"

Item {
    id: wpImportLayer
    anchors.fill: parent
    z: 150
    readonly property bool shown: globalState.wpImportOpen || globalState.wpImportDragHover
    readonly property bool busy:  globalState.wpImportState === "picking" || globalState.wpImportState === "copying"
    readonly property bool hot:   globalState.wpImportDragHover
    visible: opacity > 0.01
    opacity: shown ? 1 : 0
    Behavior on opacity { M3NumberAnim {} }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.55
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        onClicked: if (!wpImportLayer.busy) globalState.wpImportOpen = false
        onWheel: (wheel) => { wheel.accepted = true; }
    }

    Rectangle {
        id: wpImportCard
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 560)
        height: wpImportCol.implicitHeight + 64
        radius: m3.corner(28)
        color: globalState.glassMode ? ga(pal.surfaceHigh, 0.92) : pal.surfaceHigh
        scale: wpImportLayer.shown ? (wpImportLayer.hot ? 1.03 : 1) : 0.94
        Behavior on scale { M3SpringAnim { token: "spatialFast"; epsilon: 0.002 } }
        Behavior on height { M3SpringAnim { token: "spatialDefault" } }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (wheel) => { wheel.accepted = true; } }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 12
            radius: m3.corner(20)
            color: pal.primary
            opacity: wpImportLayer.hot ? 0.12 : 0
            Behavior on opacity { M3NumberAnim { duration: m3.durFast } }
        }

        Canvas {
            id: wpImportDash
            anchors.fill: parent
            anchors.margins: 12
            property color lineColor: wpImportLayer.hot ? pal.primary : pal.muted
            property bool solid: wpImportLayer.hot
            onLineColorChanged: requestPaint()
            onSolidChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = lineColor;
                ctx.lineWidth = solid ? 2.5 : 2;
                ctx.setLineDash(solid ? [] : [10, 7]);
                var r = m3.corner(20), w = width - 2, h = height - 2;
                ctx.beginPath();
                ctx.roundedRect(1, 1, w, h, r, r);
                ctx.stroke();
            }
        }

        Rectangle {
            anchors.top: parent.top; anchors.right: parent.right
            anchors.topMargin: 22; anchors.rightMargin: 22
            width: 32; height: 32; radius: m3.cCtl(m3Ib32Ma.pressed ? Math.max(4, (16) * 0.5) : (16))
            Behavior on radius { M3SpringAnim { token: "spatialFast" } }
            visible: !wpImportLayer.busy
            color: wpImportCloseHov.hovered ? pal.surfaceVar : "transparent"
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
            Text {
                anchors.centerIn: parent
                text: ""
                font.family: "Material Symbols Rounded"; font.pixelSize: 18
                color: pal.colorOnSurfVar
            }
            HoverHandler { id: wpImportCloseHov; cursorShape: Qt.PointingHandCursor }
            MouseArea { id: m3Ib32Ma; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: globalState.wpImportOpen = false }
        }

        SettingsWallpaperImport { id: wpImportCol }
    }
}
