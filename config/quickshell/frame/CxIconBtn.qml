import QtQuick
import ".."
import "../ui"

// Round tile button for the calendar card (card tile tone, squish on press, optional filled primary look)
Rectangle {
    id: btn
    property string icon: ""
    property bool primary: false
    property real size: 36
    signal clicked()
    width: size; height: size
    Spring { id: btnP; token: "spatialFast"; target: btnMa.pressed ? 0.88 : 1 }
    Spring { id: btnR; token: "spatialFast"; target: btnMa.pressed ? m3.cCtl(10) : btn.size / 2 }
    radius: Math.min(size / 2, btnR.value)
    scale: btnP.value
    color: primary ? m3.primary : m3.cardTileHi
    Behavior on color { M3ColorAnim { ms: m3.durFast } }
    opacity: enabled ? 1 : 0.38
    StateLayer { anchors.fill: parent; radius: parent.radius; color: btn.primary ? m3.inkPrimary : m3.inkSurface; hovered: btnMa.containsMouse; pressed: btnMa.pressed }
    EIcon { anchors.centerIn: parent; name: btn.icon; size: Math.round(btn.size * 0.55); color: btn.primary ? m3.inkPrimary : m3.inkSurface }
    MouseArea {
        id: btnMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
        onWheel: (w) => w.accepted = false
    }
}
