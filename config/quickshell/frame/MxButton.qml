import QtQuick
import ".."
import "../ui"

// Media transport button: press squishes the shape and nudges the icon by `nudge` px
Rectangle {
    id: mxb
    property string icon: ""
    property real iconSize: 22
    property bool primary: false
    property real nudge: 0
    property real baseRadius: height / 2
    property real pressRadius: m3.cCtl(12)
    signal activated()
    implicitWidth: 48
    implicitHeight: 48

    Spring { id: mxbR; token: "spatialFast"; target: mxbMa.pressed ? mxb.pressRadius : mxb.baseRadius }
    Spring { id: mxbS; token: "spatialFast"; target: mxbMa.pressed ? 0.92 : 1 }
    Spring { id: mxbN; token: "spatialFast"; target: 0 }
    radius: Math.min(height / 2, Math.max(0, mxbR.value))
    scale: mxbS.value
    color: primary ? m3.primary : m3.cardTileHi
    Behavior on color { M3ColorAnim { ms: m3.durFast } }

    StateLayer {
        anchors.fill: parent
        radius: parent.radius
        color: mxb.primary ? m3.inkPrimary : m3.inkSurface
        hovered: mxbMa.containsMouse; pressed: mxbMa.pressed
    }
    EIcon {
        id: mxbIcon
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: mxbN.value
        name: mxb.icon
        size: mxb.iconSize
        filled: true
        color: mxb.primary ? m3.inkPrimary : m3.inkSurfaceVariant
        Behavior on color { M3ColorAnim { ms: m3.durFast } }
    }
    MouseArea {
        id: mxbMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: if (mxb.nudge !== 0) { mxbN.snap(mxb.nudge); mxbN.target = 0; }
        onClicked: mxb.activated()
        onWheel: (w) => w.accepted = false
    }
}
