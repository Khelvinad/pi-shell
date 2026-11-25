import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Plain text box for the new-account form (icon, optional prefix, error ring)
Rectangle {
    id: atf
    property alias text: atfInput.text
    property alias input: atfInput
    property string placeholder: ""
    property string icon: "person"
    property string prefix: ""
    property bool error: false
    signal accepted()
    function focusIn() { atfInput.forceActiveFocus(); }
    Layout.fillWidth: true
    implicitHeight: 52
    radius: m3.corner(26)
    color: m3.glassy(m3.surfaceContainerHighest, 0.6)
    border.width: atf.error || atfInput.activeFocus ? 2 : 0
    border.color: atf.error ? m3.error : m3.primary
    EIcon { x: 16; anchors.verticalCenter: parent.verticalCenter; name: atf.icon; color: atf.error ? m3.error : m3.inkSurfaceVariant }
    EText {
        id: atfPrefix
        x: 52; anchors.verticalCenter: parent.verticalCenter
        visible: atf.prefix !== ""
        width: visible ? implicitWidth : 0
        role: "bodyLarge"; color: m3.inkSurfaceVariant; text: atf.prefix
    }
    TextInput {
        id: atfInput
        x: 52 + atfPrefix.width; width: parent.width - x - 16
        height: parent.height
        verticalAlignment: TextInput.AlignVCenter
        color: m3.inkSurface; font.family: m3.fontBody; font.pixelSize: Math.round(15 * m3.fs)
        selectByMouse: true; clip: true
        selectionColor: m3.primary; selectedTextColor: m3.inkPrimary
        onAccepted: atf.accepted()
        EText {
            anchors.verticalCenter: parent.verticalCenter
            visible: parent.text === "" && atf.prefix === ""
            role: "bodyLarge"; color: m3.inkSurfaceVariant
            text: atf.placeholder
        }
    }
}
