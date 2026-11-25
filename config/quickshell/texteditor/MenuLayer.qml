pragma ComponentBehavior: Bound
import QtQuick

Item {
    required property var ed
    anchors.fill: parent
    visible: ed.menuOpen
    z: 60
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: { ed.closeMenu(); ed.refocus(); }
        onWheel: (w) => ed.closeMenu()
    }
    MenuPanel {
        id: menuBox
        items: ed.menuItems
        shown: ed.menuOpen
        level: 0
        width: ed.menuW
        x: Math.max(6, Math.min(ed.menuX, ed.rootBg.width - width - 6))
        y: ed.menuY + height <= ed.rootBg.height - 6 ? ed.menuY : Math.max(6, ed.menuY - height)
    }
    MenuPanel {
        id: subBox
        items: ed.subItems
        shown: ed.subOpen && ed.menuOpen
        level: 1
        width: ed.subW
        x: ed.subX + width <= ed.rootBg.width - 6 ? ed.subX : Math.max(6, ed.subAltX)
        y: Math.max(6, Math.min(ed.subY, ed.rootBg.height - height - 6))
    }
}
