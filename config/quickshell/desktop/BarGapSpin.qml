import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// "Module spacing:" spin box; on pills bars it is the gap between pills (all bars share it)
RowLayout {
    id: spin
    readonly property real gap: globalState.barModuleGap
    Layout.fillWidth: true
    spacing: 8

    Text {
        Layout.fillWidth: true
        text: tr("bar_gap_label")
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
        color: desktopEditorMainMenu.cText
    }
    PressIconButton {
        size: 30; cornerRadius: m3.cCtl(15); icon: ""; iconSize: 17
        iconColor: desktopEditorMainMenu.cText; idleColor: desktopEditorMainMenu.cOff; hoverColor: desktopEditorMainMenu.cSectionHov
        clickEnabled: spin.gap > 0
        opacity: clickEnabled ? 1 : 0.4
        onClicked: setBarGap(spin.gap - 2)
    }
    Rectangle {
        Layout.preferredWidth: 72; Layout.preferredHeight: 30
        radius: 15
        color: desktopEditorMainMenu.cOff
        Text {
            anchors.centerIn: parent
            text: Math.round(spin.gap) + " px"
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: desktopEditorMainMenu.cText
        }
        WheelHandler {
            onWheel: (e) => setBarGap(spin.gap + (e.angleDelta.y > 0 ? 2 : -2))
        }
    }
    PressIconButton {
        size: 30; cornerRadius: m3.cCtl(15); icon: ""; iconSize: 17
        iconColor: desktopEditorMainMenu.cText; idleColor: desktopEditorMainMenu.cOff; hoverColor: desktopEditorMainMenu.cSectionHov
        clickEnabled: spin.gap < globalState.barGapMax
        opacity: clickEnabled ? 1 : 0.4
        onClicked: setBarGap(spin.gap + 2)
    }
}
