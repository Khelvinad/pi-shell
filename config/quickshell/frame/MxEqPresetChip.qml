import QtQuick
import ".."
import "../ui"

// EQ preset chip: selected = tonal pill with a check, others = tile chips; squish on press
Rectangle {
    id: chip
    property string name: ""
    property bool sel: false
    signal picked()
    height: 36
    width: chipTxt.implicitWidth + (sel ? 44 : 28)
    Behavior on width { M3SpringAnim { token: "spatialFast" } }
    Spring { id: chipR; token: "spatialFast"; target: chip.sel ? 18 : m3.cCtl(10) }
    Spring { id: chipP; token: "spatialFast"; target: chipMa.pressed ? 0.92 : 1 }
    radius: chipR.value
    scale: chipP.value
    color: sel ? m3.secondaryContainer : m3.cardTile
    border.width: sel ? 0 : 1
    border.color: m3.outlineVariant
    Behavior on color { M3ColorAnim { ms: m3.durFast } }
    StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: chipMa.containsMouse; pressed: chipMa.pressed }
    Row {
        anchors.centerIn: parent
        spacing: 4
        EIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.sel
            name: "check"; size: 17
            color: m3.inkSecondaryContainer
        }
        Text {
            id: chipTxt
            anchors.verticalCenter: parent.verticalCenter
            text: chip.name
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Medium
            color: chip.sel ? m3.inkSecondaryContainer : m3.inkSurface
        }
    }
    MouseArea {
        id: chipMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.picked()
        onWheel: (w) => w.accepted = false
    }
}
