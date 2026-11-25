import QtQuick
import QtQuick.Window
import "../appkit"

Rectangle {
    id: ib
    readonly property var gal: Window.window
    property string glyph: ""
    property bool active: false
    property bool danger: false
    property bool onDark: false
    property real gsize: 20
    signal clicked()
    implicitWidth: gal.px(38)
    implicitHeight: gal.px(38)
    width: implicitWidth
    height: implicitHeight
    radius: gal.rc(height / 2)
    opacity: enabled ? 1 : 0.35
    color: active ? gal.ga(gal.cPrimary, 0.20)
         : (ibHov.hovered ? (onDark ? Qt.rgba(1, 1, 1, 0.14) : (danger ? gal.ga(gal.cError, 0.16) : gal.hovCol)) : "transparent")
    Behavior on color { ColorAnimation { duration: gal.themeSwitching ? 0 : 160; easing.type: Easing.OutCubic } }
    Glyph {
        anchors.centerIn: parent
        text: ib.glyph
        size: ib.gsize
        color: ib.onDark ? "white" : (ib.active ? gal.cPrimary : (ib.danger && ibHov.hovered ? gal.cError : gal.cOnSurfVar))
    }
    HoverHandler { id: ibHov; cursorShape: Qt.PointingHandCursor }
    MouseArea { anchors.fill: parent; onClicked: ib.clicked() }
}
