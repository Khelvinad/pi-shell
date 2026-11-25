import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Search box for countries, states and municipalities
Rectangle {
    id: wlsf
    property var logic
    property alias text: wlsfInput.text
    Layout.fillWidth: true
    implicitHeight: 52
    radius: m3.corner(26)
    color: m3.glassy(m3.surfaceContainerHighest, 0.6)
    border.width: wlsfInput.activeFocus ? 2 : 0
    border.color: m3.primary
    EIcon { x: 16; anchors.verticalCenter: parent.verticalCenter; name: "search"; color: m3.inkSurfaceVariant }
    TextInput {
        id: wlsfInput
        x: 52; width: parent.width - 52 - 52
        anchors.verticalCenter: parent.verticalCenter
        color: m3.inkSurface; font.family: m3.fontBody; font.pixelSize: Math.round(15 * m3.fs)
        selectByMouse: true; clip: true
        selectionColor: m3.primary; selectedTextColor: m3.inkPrimary
        onTextChanged: wlsf.logic.setQuery(text)
        Keys.onEscapePressed: text = ""
        EText {
            anchors.verticalCenter: parent.verticalCenter
            visible: parent.text === ""
            role: "bodyLarge"; color: m3.inkSurfaceVariant
            text: tr("wloc_search")
        }
    }
    EIconButton {
        visible: wlsfInput.text !== ""
        anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
        icon: "close"
        onClicked: wlsfInput.text = ""
    }
}
