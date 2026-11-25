import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Settings > Power: icon + title + switch, with a hint below
ColumnLayout {
    id: psRow
    property string icon: ""
    property string title: ""
    property string hint: ""
    property bool checked: false
    signal toggled()
    Layout.fillWidth: true
    spacing: 4

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Text { text: psRow.icon; font.family: "Material Symbols Rounded"; font.pixelSize: 16; color: pal.primary }
        Text {
            Layout.fillWidth: true
            text: psRow.title
            wrapMode: Text.WordWrap
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: pal.colorOnSurfVar
        }
        ESwitch { checked: psRow.checked; onToggled: psRow.toggled() }
    }
    Text {
        Layout.fillWidth: true
        visible: psRow.hint !== ""
        text: psRow.hint
        wrapMode: Text.WordWrap
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
        color: pal.mutedDeep
    }
}
