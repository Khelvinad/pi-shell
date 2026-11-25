import QtQuick
import "../ui" as RcUi

Item {
    id: lyrTrack
    property alias lyrMa: lyrMa
    required property var ls
    y: ls.rulerH + ls.trackH + ls.px(8)
    width: parent.width; height: ls.trackH

    Repeater {
        model: ls.blocks.length
        delegate: Item {
            id: blk
            required property int index
            readonly property var b: ls.blocks[index] || null
            readonly property real x0: b ? ls.t2x(b.lines[0].t) : 0
            readonly property real x1: b ? ls.t2x(b.end) : 0
            readonly property bool sel: b ? ls.isSel(b.id) : false
            readonly property bool hasFocus: b ? ls.focB === b.id : false
            visible: !!b && x1 > -10 && x0 < lyrTrack.width + 10
            x: x0; width: Math.max(3, x1 - x0)
            y: ls.px(5); height: lyrTrack.height - ls.px(10)
            Rectangle {
                anchors.fill: parent
                radius: ls.rc(ls.px(10))
                color: blk.sel ? ls.ga(ls.cPri, 0.30) : ls.ga(ls.cPri, 0.14)
                border.width: blk.sel ? 2 : 1
                border.color: blk.sel ? ls.cPri : ls.ga(ls.cPri, 0.35)
                clip: true
                Repeater {
                    model: blk.b ? blk.b.lines.length : 0
                    delegate: Item {
                        id: ln
                        required property int index
                        readonly property var l: blk.b ? blk.b.lines[index] : null
                        readonly property real lx: l ? ls.t2x(l.t) - blk.x0 : 0
                        readonly property real rx: blk.b ? ls.t2x(ls.lineEnd(blk.b, index)) - blk.x0 : 0
                        readonly property bool foc: blk.hasFocus && ls.focI === index
                        readonly property bool isNow: !!l && ls.playT >= l.t && ls.playT < (blk.b ? ls.lineEnd(blk.b, index) : 0)
                        readonly property bool cut: { var _ = ls.segs; return !!l && !ls.segOnAt(l.t); }
                        x: lx; width: Math.max(1, rx - lx); height: parent.height
                        visible: rx > -2 && lx < blk.width + 2 && blk.x0 + lx < lyrTrack.width
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: ls.rc(ls.px(7))
                            visible: ln.foc || ln.cut
                            color: ln.cut ? ls.ga(ls.cErr, 0.16) : ls.ga(ls.cPri, 0.28)
                            border.width: ln.foc ? 1 : 0
                            border.color: ls.ga(ls.cPri, 0.8)
                        }
                        Rectangle {
                            visible: ln.index > 0
                            x: 0; y: ls.px(6); width: 2; height: parent.height - ls.px(12)
                            radius: ls.rc(1)
                            color: ls.ga(ls.cPri, blk.sel ? 0.75 : 0.45)
                        }
                        Text {
                            x: ls.px(6); y: ls.px(6)
                            width: parent.width - ls.px(10); height: parent.height - ls.px(12)
                            visible: width > ls.px(14)
                            text: ln.l ? ln.l.s : ""
                            wrapMode: width > ls.px(70) ? Text.WordWrap : Text.NoWrap
                            maximumLineCount: Math.max(1, Math.floor(height / (font.pixelSize * 1.25)))
                            elide: Text.ElideRight; RcUi.Marquee {}
                            font.family: ls.fB; font.pixelSize: ls.px(11)
                            font.weight: ln.isNow ? Font.Bold : Font.Medium
                            color: ln.cut ? ls.cErr : ln.isNow ? ls.cText : ls.ga(ls.cText, 0.78)
                        }
                    }
                }
            }
            Rectangle { visible: blk.sel; x: 0; y: parent.height / 2 - height / 2; width: ls.px(4); height: Math.min(ls.px(26), parent.height - ls.px(10)); radius: ls.rc(2); color: ls.cPri }
            Rectangle { visible: blk.sel; x: parent.width - width; y: parent.height / 2 - height / 2; width: ls.px(4); height: Math.min(ls.px(26), parent.height - ls.px(10)); radius: ls.rc(2); color: ls.cPri }
        }
    }
    Column {
        anchors.centerIn: parent
        z: 2
        visible: !ls.loading && ls.blocks.length === 0
        spacing: ls.px(8)
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ls.tx("Esta canción no tiene letra", "This song has no lyrics")
            font.family: ls.fB; font.pixelSize: ls.px(12); color: ls.cMuted
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: ls.px(6)
            Pill { glyph: "travel_explore"; label: ls.tx("Buscar en LRCLIB", "Search LRCLIB"); primary: true; onClicked: ls.fetchOnline() }
            Pill { glyph: "upload_file"; label: ls.tx("Importar .lrc", "Import .lrc"); onClicked: ls.importFile() }
        }
    }
    MouseArea {
        id: lyrMa
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        preventStealing: true
        property int hk: 0
        cursorShape: { var _ = hk + ls.blocks.length; return ls.lyrCursor(ls.hitLyr(mouseX), pressed); }
        onPressed: (m) => ls.lyrPress(m, lyrMa)
        onPositionChanged: (m) => { if (pressed) ls.lyrMove(m); else hk++; }
        onReleased: ls.lyrRelease()
        onDoubleClicked: (m) => { if (ls.hitLyr(m.x).kind === "body") { lineText.input.forceActiveFocus(); lineText.input.selectAll(); } }
        onWheel: (w) => ls.wheel(w, w.x)
    }
}
