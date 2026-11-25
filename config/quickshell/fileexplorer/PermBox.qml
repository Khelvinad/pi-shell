import QtQuick
import QtQuick.Window
import "../appkit"

Rectangle {
    id: pbx
    readonly property var fm: Window.window
    property bool on: false
    property bool editable: true
    signal toggled()
    width: fm.px(44)
    height: fm.px(28)
    radius: fm.rc(9)
    color: on ? fm.cPrimary : (pbxHov.hovered && editable ? Qt.lighter(fm.trackCol, 1.7) : fm.trackCol)
    opacity: editable ? 1 : 0.6
    Behavior on color { ColorAnimation { duration: fm.themeSwitching ? 0 : 160 } }
    Glyph {
        anchors.centerIn: parent
        text: pbx.on ? "check" : "remove"
        size: fm.px(16)
        color: pbx.on ? fm.cOnPrimary : fm.cMuted
    }
    HoverHandler { id: pbxHov; enabled: pbx.editable; cursorShape: Qt.PointingHandCursor }
    MouseArea { anchors.fill: parent; enabled: pbx.editable; onClicked: pbx.toggled() }
}
