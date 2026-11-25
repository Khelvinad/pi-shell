import QtQuick
import QtQuick.Window
import QtQuick.Controls

ScrollBar {
    id: sb
    readonly property var win: Window.window
    policy: ScrollBar.AsNeeded
    property real thickness: 6
    minimumSize: 0.06
    contentItem: Rectangle {
        implicitWidth: sb.thickness
        implicitHeight: sb.thickness
        radius: win.rc(sb.thickness / 2)
        color: win.ga(win.cOnSurfVar, sb.pressed ? 0.55 : (sb.hovered ? 0.42 : 0.26))
        opacity: sb.size < 1 && (sb.active || sb.hovered) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
    }
    background: Item {}
}
