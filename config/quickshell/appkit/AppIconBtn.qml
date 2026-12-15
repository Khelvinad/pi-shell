import QtQuick
import QtQuick.Window

Rectangle {
    id: ib
    readonly property var win: Window.window
    property string glyph: ""
    property string tip: ""
    property bool active: false
    property bool danger: false
    property real gsize: 18
    signal clicked()
    implicitWidth: 32
    implicitHeight: 32
    width: implicitWidth
    height: implicitHeight
    radius: win.rc(Math.min(10, height / 2))
    border.width: active ? 1 : 0
    border.color: win.ga(win.cPrimary, win.alloyLine * 0.75)
    opacity: enabled ? 1 : 0.35
    color: active ? win.ga(win.cPrimary, 0.18)
         : (ibHov.hovered ? (danger ? win.ga(win.cError, 0.16) : win.hovCol) : "transparent")
    Behavior on color { ColorAnimation { duration: win.themeSwitching ? 0 : 160; easing.type: Easing.OutCubic } }
    Glyph {
        anchors.centerIn: parent
        text: ib.glyph
        size: ib.gsize
        color: ib.active ? win.cPrimary : (ib.danger && ibHov.hovered ? win.cError : win.cOnSurfVar)
        Behavior on color { ColorAnimation { duration: win.themeSwitching ? 0 : 160 } }
    }
    HoverHandler {
        id: ibHov
        cursorShape: Qt.PointingHandCursor
        onHoveredChanged: { if (hovered && ib.tip !== "") win.showTip(ib.tip, ib); else win.hideTip(ib); }
    }
    MouseArea { anchors.fill: parent; onClicked: { win.hideTip(ib); ib.clicked(); } }
}
