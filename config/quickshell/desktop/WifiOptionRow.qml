import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Switch row used in the Wi-Fi module settings dock
Rectangle {
    id: row
    property string icon: ""
    property string label: ""
    property string desc: ""
    property bool checked: false
    signal toggled()
    Layout.fillWidth: true
    implicitHeight: rowLay.implicitHeight + 20
    radius: m3.corner(16)
    color: rowMa.containsMouse ? desktopEditorMainMenu.cSectionHov : desktopEditorMainMenu.cSection
    Behavior on color { M3ColorAnim { ms: m3.durFast } }
    MouseArea { id: rowMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.toggled() }
    RowLayout {
        id: rowLay
        anchors.fill: parent
        anchors.leftMargin: 12; anchors.rightMargin: 12
        spacing: 12
        Text { text: row.icon; font.family: "Material Symbols Rounded"; font.pixelSize: 20; color: desktopEditorMainMenu.cOn }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text { Layout.fillWidth: true; text: row.label; elide: Text.ElideRight; Marquee {} font.family: globalState.fontPrimary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.DemiBold; color: desktopEditorMainMenu.cText }
            Text { Layout.fillWidth: true; text: row.desc; wrapMode: Text.WordWrap; font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); color: desktopEditorMainMenu.cMuted }
        }
        ESwitch { checked: row.checked; onToggled: row.toggled() }
    }
}
