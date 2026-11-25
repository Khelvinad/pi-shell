import QtQuick
import QtQuick.Layouts
import "../ui"

// Label + editable text, submitted on Enter or focus loss
Rectangle {
    id: wtf
    property string label: ""
    property string value: ""
    signal submitted(string text)
    Layout.fillWidth: true
    implicitHeight: 44
    radius: m3.corner(22)
    color: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
    border.width: field.activeFocus ? 2 : 0
    border.color: pal.primary

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16; anchors.rightMargin: 16
        spacing: 12
        Text {
            text: wtf.label
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
            color: pal.muted
        }
        TextInput {
            id: field
            Layout.fillWidth: true
            text: wtf.value
            color: pal.colorOnSurface
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Medium
            selectByMouse: true; clip: true
            selectionColor: pal.primary; selectedTextColor: pal.colorOnPrimary
            onEditingFinished: { wtf.submitted(text); text = Qt.binding(function () { return wtf.value; }); }
        }
    }
}
