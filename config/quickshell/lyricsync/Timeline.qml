import QtQuick
import "../appkit"

Rectangle {
    id: tl
    property alias lyrMa: lyrTrack.lyrMa
    property alias audMa: audTrack.audMa
    required property var ls
    anchors.top: ls.toolbar.bottom; anchors.topMargin: ls.px(10)
    x: ls.px(14); width: parent.width - ls.px(28)
    height: ls.rulerH + ls.trackH * 2 + ls.px(8) + ls.ovH + ls.px(8)
    radius: ls.rc(ls.px(18))
    color: ls.light ? Qt.rgba(0, 0, 0, 0.035) : Qt.rgba(0, 0, 0, 0.2)
    border.width: 1; border.color: ls.cLine
    clip: true

    TrackHeaders { id: hdrs; ls: tl.ls }
    Rectangle { x: ls.hdrW - 1; y: 0; width: 1; height: ls.rulerH + ls.trackH * 2 + ls.px(8); color: ls.cLine }

    Item {
        id: lane
        x: ls.hdrW; y: 0
        width: tl.width - ls.hdrW - ls.px(6)
        height: ls.rulerH + ls.trackH * 2 + ls.px(8)
        clip: true
        onWidthChanged: ls.viewW = width
        Component.onCompleted: ls.viewW = width

        TlRuler { id: ruler; ls: tl.ls }

        AudioTrack { id: audTrack; ls: tl.ls }
        Rectangle { y: ls.rulerH + ls.trackH + ls.px(3); width: parent.width; height: 1; color: ls.cLine }

        LyricTrack { id: lyrTrack; ls: tl.ls }

        Repeater {
            model: ls.segs.length
            delegate: Rectangle {
                required property int index
                readonly property var g: ls.segs[index] || ({ s: 0, e: 0, on: true })
                visible: !g.on
                x: ls.t2x(g.s); width: ls.t2x(g.e) - ls.t2x(g.s)
                y: lyrTrack.y; height: lyrTrack.height
                color: ls.ga(ls.cSurf, 0.55)
                border.width: 0
            }
        }

        Rectangle {
            visible: ls.snapGuide >= 0
            x: Math.round(ls.t2x(ls.snapGuide)); y: ls.rulerH
            width: 1; height: parent.height - ls.rulerH
            color: ls.cTer
        }
        Item {
            id: playhead
            x: Math.round(ls.t2x(ls.playT)); y: 0
            visible: x > -8 && x < lane.width + 8
            width: 1; height: parent.height
            Rectangle { x: 0; y: ls.px(10); width: 2; height: parent.height - ls.px(10); color: ls.cTer }
            Rectangle {
                x: -ls.px(6) + 1; y: ls.px(2)
                width: ls.px(12); height: ls.px(12); radius: ls.rc(ls.px(3))
                rotation: 45
                color: ls.cTer
            }
        }
    }

    TlOverview { id: ovBox; ls: tl.ls; tl: tl }
    Text {
        anchors.centerIn: parent
        visible: ls.loading
        text: ls.tx("Cargando…", "Loading…")
        font.family: ls.fB; font.pixelSize: ls.px(13); color: ls.cMuted
    }
}
