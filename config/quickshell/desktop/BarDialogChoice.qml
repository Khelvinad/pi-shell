import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Stacked option list used in Bar Settings cards (one is selected)
ColumnLayout {
    id: choice
    property var options: []
    property string current: ""
    signal picked(string value)
    Layout.fillWidth: true
    spacing: 4

    Repeater {
        model: choice.options
        Rectangle {
            required property var modelData
            readonly property bool sel: modelData.value === choice.current
            Layout.fillWidth: true
            Layout.preferredHeight: 30
            radius: 15
            color: sel ? desktopEditorMainMenu.cOn : (optMa.containsMouse ? desktopEditorMainMenu.cSectionHov : desktopEditorMainMenu.cOff)
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
            Text {
                anchors.centerIn: parent
                width: parent.width - 12
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight; Marquee {}
                text: modelData.label
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                color: parent.sel ? desktopEditorMainMenu.cOnTxt : desktopEditorMainMenu.cText
            }
            MouseArea {
                id: optMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: choice.picked(modelData.value)
            }
        }
    }
}
