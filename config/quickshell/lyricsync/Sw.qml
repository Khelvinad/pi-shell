import QtQuick
import QtQuick.Window

Rectangle {
    id: sw
    readonly property var ls: { for (var p = parent; p; p = p.parent) if (p.lsRef) return p.lsRef; return Window.window ? Window.window.lyricSync : null; }
    property bool checked: false
    signal toggled()
    width: ls.px(40); height: ls.px(24)
    radius: ls.rc(height / 2)
    color: checked ? ls.cPri : ls.ga(ls.cVar, 0.12)
    border.width: checked ? 0 : 2
    border.color: ls.cMuted
    Rectangle {
        readonly property real d: sw.checked ? sw.height - ls.px(8) : sw.height - ls.px(12)
        width: d; height: d; radius: ls.rc(d / 2)
        anchors.verticalCenter: parent.verticalCenter
        x: sw.checked ? sw.width - d - ls.px(4) : ls.px(6)
        color: sw.checked ? ls.cOnPri : ls.cMuted
        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: sw.toggled() }
}
