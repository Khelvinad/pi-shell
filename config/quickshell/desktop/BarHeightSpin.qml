import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// "Bar height:" spin box (steps of 2 px, like Plasma's panel height)
RowLayout {
    id: spin
    property string edge: ""
    readonly property real size: barSizeAt(edge)
    Layout.fillWidth: true
    spacing: 8

    Text {
        Layout.fillWidth: true
        text: tr("bar_height_label")
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
        color: desktopEditorMainMenu.cText
    }
    PressIconButton {
        size: 30; cornerRadius: m3.cCtl(15); icon: ""; iconSize: 17
        iconColor: desktopEditorMainMenu.cText; idleColor: desktopEditorMainMenu.cOff; hoverColor: desktopEditorMainMenu.cSectionHov
        clickEnabled: spin.size > globalState.barSizeMin
        opacity: clickEnabled ? 1 : 0.4
        onClicked: setBarSize(spin.edge, spin.size - 2, true)
    }
    Rectangle {
        Layout.preferredWidth: 72; Layout.preferredHeight: 30
        radius: 15
        color: desktopEditorMainMenu.cOff
        Text {
            anchors.centerIn: parent
            text: Math.round(spin.size) + " px"
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: desktopEditorMainMenu.cText
        }
        WheelHandler {
            onWheel: (e) => setBarSize(spin.edge, spin.size + (e.angleDelta.y > 0 ? 2 : -2), true)
        }
    }
    PressIconButton {
        size: 30; cornerRadius: m3.cCtl(15); icon: ""; iconSize: 17
        iconColor: desktopEditorMainMenu.cText; idleColor: desktopEditorMainMenu.cOff; hoverColor: desktopEditorMainMenu.cSectionHov
        clickEnabled: spin.size < globalState.barSizeMax
        opacity: clickEnabled ? 1 : 0.4
        onClicked: setBarSize(spin.edge, spin.size + 2, true)
    }
}
