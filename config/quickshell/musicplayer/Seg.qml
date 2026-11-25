import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: seg
    property var mp: null
    property var options: []
    property var current
    property real segHeight: mp.px(40)
    property real cellW: 0
    property real gap: mp.px(2)
    signal picked(var value)
    readonly property int _n: options ? options.length : 0
    implicitWidth: cellW > 0 ? _n * cellW + (_n - 1) * gap : _n * mp.px(104) + (_n - 1) * gap
    implicitHeight: segHeight
    width: implicitWidth
    height: implicitHeight
    opacity: enabled ? 1 : 0.38
    Repeater {
        model: seg._n
        delegate: Item {
            id: sc
            required property int index
            readonly property var opt: seg.options[index] || ({})
            readonly property bool sel: seg.current === opt.value
            readonly property bool first: index === 0
            readonly property bool last: index === seg._n - 1
            readonly property real cw: (seg.width - seg.gap * (seg._n - 1)) / Math.max(1, seg._n)
            x: index * (cw + seg.gap)
            width: cw
            height: seg.segHeight
            Spring { mp: seg.mp; id: scSel; token: "spatialFast"; eps: 0.002; target: sc.sel ? 1 : 0 }
            Spring { mp: seg.mp; id: scP; token: "spatialFast"; eps: 0.002; target: scMa.pressed ? 1 : 0 }
            Spring { mp: seg.mp; id: scS; token: "effectsFast"; target: scMa.pressed ? 0.12 : (scMa.containsMouse ? 0.08 : 0) }
            readonly property real outer: mp.rc(height / 2)
            readonly property real inner: mp.rc(seg.segHeight <= mp.px(32) ? mp.px(4) : mp.px(8))
            readonly property real f: Math.max(0, Math.min(1, scSel.value))
            readonly property real rL: Math.max(0, ((first ? outer : inner) + (outer - (first ? outer : inner)) * f) * (1 - 0.35 * scP.value))
            readonly property real rR: Math.max(0, ((last ? outer : inner) + (outer - (last ? outer : inner)) * f) * (1 - 0.35 * scP.value))
            readonly property color fg: sc.sel ? mp.cOnPrimary : mp.cOnSurfVar
            Rectangle {
                anchors.fill: parent
                topLeftRadius: sc.rL; bottomLeftRadius: sc.rL
                topRightRadius: sc.rR; bottomRightRadius: sc.rR
                color: sc.sel ? mp.cPrimary : mp.m3High
                Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : 160 } }
            }
            Rectangle {
                anchors.fill: parent
                topLeftRadius: sc.rL; bottomLeftRadius: sc.rL
                topRightRadius: sc.rR; bottomRightRadius: sc.rR
                color: sc.fg
                opacity: Math.max(0, scS.value)
            }
            Row {
                anchors.centerIn: parent
                spacing: mp.px(6)
                Glyph {
                    id: scIco
                    visible: (sc.opt.icon || "") !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: sc.opt.icon || ""
                    size: seg.segHeight <= mp.px(32) ? mp.px(18) : mp.px(20)
                    color: sc.fg
                }
                T {
                    mp: seg.mp
                    visible: (sc.opt.label || "") !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, sc.width - mp.px(16) - (scIco.visible ? scIco.width + mp.px(6) : 0))
                    role: "labelLarge"
                    emph: sc.sel
                    text: sc.opt.label || ""
                    color: sc.fg
                }
            }
            MouseArea {
                id: scMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onContainsMouseChanged: { if (containsMouse && sc.opt.tip) mp.showTip(sc.opt.tip, sc); else mp.hideTip(sc); }
                onClicked: if (!sc.sel) seg.picked(sc.opt.value)
            }
        }
    }
}
