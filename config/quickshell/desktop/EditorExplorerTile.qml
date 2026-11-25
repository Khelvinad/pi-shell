import QtQuick
import ".."
import "../ui"

// One explorer entry: big icon, name and an "added" check
Rectangle {
    id: tile
    property var entry: ({})
    signal activated()
    radius: m3.corner(16)
    color: tileMa.containsMouse ? desktopEditorMainMenu.cSectionHov : (entry.on ? ga(desktopEditorMainMenu.cOn, 0.14) : desktopEditorMainMenu.cOff)
    border.width: entry.on ? 1.5 : 0
    border.color: ga(desktopEditorMainMenu.cOn, 0.7)
    Behavior on color { M3ColorAnim { ms: m3.durFast } }

    Column {
        anchors.centerIn: parent
        width: parent.width - 12
        spacing: 6
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.entry.icon || ""
            font.family: "Material Symbols Rounded"; font.pixelSize: 30
            color: desktopEditorMainMenu.cOn
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: tile.entry.label || ""
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight; Marquee {}
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
            color: desktopEditorMainMenu.cText
        }
    }
    Rectangle {
        visible: !!tile.entry.on
        width: 20; height: 20; radius: 10
        anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 6
        color: desktopEditorMainMenu.cOn
        Text { anchors.centerIn: parent; text: ""; font.family: "Material Symbols Rounded"; font.pixelSize: 14; color: desktopEditorMainMenu.cOnTxt }
    }
    MouseArea {
        id: tileMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.activated()
    }
}
