import QtQuick
import QtQuick.Window
import "../appkit"
import "../ui" as RcUi

Item {
    id: seg
    readonly property var fm: Window.window
    property var options: []
    property var current
    property real segHeight: fm.px(30)
    property real cellW: 0
    property real gap: 3
    property real selGrowY: 2
    property real selGrowX: 1.5
    signal picked(var value)
    readonly property int _n: options ? options.length : 0
    implicitWidth: cellW > 0 ? _n * cellW + (_n - 1) * gap : _n * fm.px(72)
    implicitHeight: segHeight + 2 * selGrowY
    width: implicitWidth
    height: implicitHeight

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
            y: seg.selGrowY
            width: cw
            height: seg.segHeight
            z: sel ? 2 : 1
            Rectangle {
                property real grow: sc.sel ? 1 : 0
                Behavior on grow { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
                x: -seg.selGrowX * grow
                y: -seg.selGrowY * grow
                width: sc.width + 2 * seg.selGrowX * grow
                height: sc.height + 2 * seg.selGrowY * grow
                readonly property real oR: fm.rc(seg.segHeight / 2)
                readonly property real rL: sc.sel ? fm.rc(10) : (sc.first ? oR : fm.rc(6))
                readonly property real rR: sc.sel ? fm.rc(10) : (sc.last ? oR : fm.rc(6))
                topLeftRadius: rL; bottomLeftRadius: rL
                topRightRadius: rR; bottomRightRadius: rR
                color: sc.sel ? fm.cPrimary : (scHov.hovered ? Qt.lighter(fm.trackCol, 1.6) : fm.trackCol)
                Behavior on topLeftRadius { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                Behavior on bottomLeftRadius { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                Behavior on topRightRadius { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                Behavior on bottomRightRadius { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: fm.themeSwitching ? 0 : 200; easing.type: Easing.OutCubic } }
            }
            Row {
                anchors.centerIn: parent
                spacing: 5
                Glyph {
                    id: scIco
                    visible: (sc.opt.icon || "") !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: sc.opt.icon || ""
                    size: fm.px(16)
                    color: sc.sel ? fm.cOnPrimary : fm.cOnSurfVar
                }
                Text {
                    visible: (sc.opt.label || "") !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, sc.width - 12 - (scIco.visible ? scIco.width + 5 : 0))
                    text: sc.opt.label || ""
                    elide: Text.ElideRight; RcUi.Marquee {}
                    font.family: fm.fontB
                    font.pixelSize: fm.px(11.5)
                    font.weight: sc.sel ? Font.DemiBold : Font.Medium
                    color: sc.sel ? fm.cOnPrimary : fm.cOnSurfVar
                }
            }
            HoverHandler {
                id: scHov
                cursorShape: Qt.PointingHandCursor
                onHoveredChanged: { if (hovered && sc.opt.tip) fm.showTip(sc.opt.tip, sc); else fm.hideTip(sc); }
            }
            MouseArea { anchors.fill: parent; onClicked: if (!sc.sel) seg.picked(sc.opt.value) }
        }
    }
}
