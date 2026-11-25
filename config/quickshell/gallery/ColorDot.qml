import QtQuick
import QtQuick.Window

Item {
    id: cd
    readonly property var gal: Window.window
    property color dot: "white"
    property bool sel: false
    signal clicked()
    width: gal.px(30); height: gal.px(36)
    Rectangle {
        anchors.centerIn: parent
        width: cd.sel ? gal.px(26) : gal.px(20); height: width; radius: gal.rc(width / 2)
        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
        color: cd.dot
        border.width: cd.sel ? 2 : 1
        border.color: cd.sel ? gal.cPrimary : gal.ga(gal.cOnSurface, 0.3)
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cd.clicked() }
}
