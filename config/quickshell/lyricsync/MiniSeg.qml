import QtQuick
import QtQuick.Window

Row {
    id: sg
    readonly property var ls: { for (var p = parent; p; p = p.parent) if (p.lsRef) return p.lsRef; return Window.window ? Window.window.lyricSync : null; }
    property var options: []
    property var current
    signal picked(var value)
    spacing: ls.px(3)
    Repeater {
        model: sg.options.length
        delegate: Rectangle {
            id: sc
            required property int index
            readonly property var opt: sg.options[index] || ({})
            readonly property bool sel: sg.current === opt.value
            width: scT.implicitWidth + ls.px(22); height: ls.px(30)
            topLeftRadius: ls.rc(index === 0 ? height / 2 : ls.px(6))
            bottomLeftRadius: ls.rc(index === 0 ? height / 2 : ls.px(6))
            topRightRadius: ls.rc(index === sg.options.length - 1 ? height / 2 : ls.px(6))
            bottomRightRadius: ls.rc(index === sg.options.length - 1 ? height / 2 : ls.px(6))
            color: sel ? ls.cPri : (scHov.hovered ? ls.ga(ls.cVar, 0.18) : ls.ga(ls.cVar, 0.1))
            Behavior on color { ColorAnimation { duration: ls.mp.themeSwitching ? 0 : 160 } }
            Text {
                id: scT
                anchors.centerIn: parent
                text: sc.opt.label || ""
                font.family: ls.fB; font.pixelSize: ls.px(11.5); font.weight: sc.sel ? Font.DemiBold : Font.Medium
                color: sc.sel ? ls.cOnPri : ls.cVar
            }
            HoverHandler {
                id: scHov
                cursorShape: Qt.PointingHandCursor
                onHoveredChanged: { if (!ls.mp) return; if (hovered && sc.opt.tip) ls.mp.showTip(sc.opt.tip, sc); else ls.mp.hideTip(sc); }
            }
            MouseArea { anchors.fill: parent; onClicked: if (!sc.sel) sg.picked(sc.opt.value) }
        }
    }
}
