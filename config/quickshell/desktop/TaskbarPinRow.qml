import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// One pinned app in the taskbar settings: icon, name, move up/down and unpin
Rectangle {
    id: row
    property string appKey: ""
    property int index: 0
    property int count: 0
    height: 40
    radius: m3.corner(12)
    color: desktopEditorMainMenu.cOff

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8; anchors.rightMargin: 4
        spacing: 8
        TaskbarAppIcon { appKey: row.appKey; Layout.preferredWidth: 26; Layout.preferredHeight: 26 }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text { Layout.fillWidth: true; text: taskbarAppName(row.appKey); elide: Text.ElideRight; Marquee {} font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); color: desktopEditorMainMenu.cText }
            Text {
                visible: taskbarInternalId(row.appKey) !== ""
                text: tr("taskbar_system_app")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(9 * globalState.fontScale)
                color: desktopEditorMainMenu.cOn
            }
        }
        PressIconButton {
            size: 28; cornerRadius: m3.cCtl(14); icon: ""; iconSize: 18
            clickEnabled: row.index > 0; opacity: clickEnabled ? 1 : 0.3
            iconColor: desktopEditorMainMenu.cSub; idleColor: "transparent"; hoverColor: ga(desktopEditorMainMenu.cOn, 0.16)
            onClicked: taskbarMovePin(row.appKey, -1)
        }
        PressIconButton {
            size: 28; cornerRadius: m3.cCtl(14); icon: ""; iconSize: 18
            clickEnabled: row.index < row.count - 1; opacity: clickEnabled ? 1 : 0.3
            iconColor: desktopEditorMainMenu.cSub; idleColor: "transparent"; hoverColor: ga(desktopEditorMainMenu.cOn, 0.16)
            onClicked: taskbarMovePin(row.appKey, 1)
        }
        PressIconButton {
            size: 28; cornerRadius: m3.cCtl(14); icon: ""; iconSize: 17
            iconColor: hovered ? pal.error : desktopEditorMainMenu.cSub; idleColor: "transparent"; hoverColor: ga(pal.error, 0.14)
            onClicked: taskbarUnpin(row.appKey)
        }
    }
}
