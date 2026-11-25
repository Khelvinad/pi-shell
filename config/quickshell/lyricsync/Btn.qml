import QtQuick
import QtQuick.Window
import "../appkit"

Rectangle {
    id: bt
    readonly property var ls: { for (var p = parent; p; p = p.parent) if (p.lsRef) return p.lsRef; return Window.window ? Window.window.lyricSync : null; }
    property string glyph: ""
    property string label: ""
    property string tip: ""
    property bool active: false
    property bool danger: false
    property bool small: false
    signal clicked()
    width: small ? ls.px(28) : ls.px(34)
    height: width
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    radius: ls.rc(Math.min(ls.px(10), height / 2))
    opacity: enabled ? 1 : 0.35
    color: active ? ls.ga(ls.cPri, 0.2) : (btHov.hovered ? (danger ? ls.ga(ls.cErr, 0.16) : ls.ga(ls.cVar, 0.12)) : "transparent")
    Behavior on color { ColorAnimation { duration: ls.mp.themeSwitching ? 0 : 140 } }
    Glyph {
        anchors.centerIn: parent
        visible: bt.glyph !== ""
        text: bt.glyph
        size: bt.small ? ls.px(17) : ls.px(19)
        color: bt.active ? ls.cPri : (bt.danger && btHov.hovered ? ls.cErr : ls.cVar)
    }
    Text {
        anchors.centerIn: parent
        visible: bt.glyph === ""
        text: bt.label
        font.family: ls.fB; font.pixelSize: ls.px(12); font.weight: Font.DemiBold
        color: bt.active ? ls.cPri : ls.cVar
    }
    HoverHandler {
        id: btHov
        cursorShape: Qt.PointingHandCursor
        onHoveredChanged: { if (!ls.mp) return; if (hovered && bt.tip !== "") ls.mp.showTip(bt.tip, bt); else ls.mp.hideTip(bt); }
    }
    MouseArea { anchors.fill: parent; onClicked: { if (ls.mp) ls.mp.hideTip(bt); bt.clicked(); ls.forceActiveFocus(); } }
}
