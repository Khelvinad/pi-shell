import QtQuick
import "../appkit"

Item {
    id: audTrack
    property alias audMa: audMa
    required property var ls
    y: ls.rulerH
    width: parent.width; height: ls.trackH

    Canvas {
        id: wave
        anchors.fill: parent
        property color cOn: ls.cPri
        property color cOff: ls.cMuted
        onCOnChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var W = width, H = height, mid = H / 2, amp = H / 2 - ls.px(10);
            var P = ls.peaks, r = ls.peakRate, S = ls.segs;
            if (!P.length) {
                ctx.fillStyle = ls.css(cOn, 0.25);
                var xa = Math.max(0, ls.t2x(0)), xb = Math.min(W, ls.t2x(ls.dur));
                ctx.fillRect(xa, mid, Math.max(0, xb - xa), 1);
                return;
            }
            var on = ls.css(cOn, 0.85), off = ls.css(cOff, 0.28);
            var si = 0, cur = "";
            for (var x = 0; x < W; x++) {
                var ta = ls.x2t(x), tb = ls.x2t(x + 1);
                if (tb < 0) continue;
                if (ta > ls.dur) break;
                var i0 = Math.max(0, Math.floor(ta * r)), i1 = Math.max(i0 + 1, Math.ceil(tb * r));
                if (i0 >= P.length) break;
                var m = 0;
                for (var i = i0; i < i1 && i < P.length; i++) if (P[i] > m) m = P[i];
                while (si < S.length - 1 && ta >= S[si].e) si++;
                var st = S.length && !S[si].on ? off : on;
                if (st !== cur) { ctx.fillStyle = st; cur = st; }
                var h = Math.max(0.6, m * amp);
                ctx.fillRect(x, mid - h, 1, h * 2);
            }
        }
        Connections {
            target: ls
            function onPpsChanged() { wave.requestPaint(); }
            function onScrollXChanged() { wave.requestPaint(); }
            function onPeaksChanged() { wave.requestPaint(); }
            function onSegsChanged() { wave.requestPaint(); }
            function onDurChanged() { wave.requestPaint(); }
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }
    Repeater {
        model: ls.segs.length
        delegate: Rectangle {
            required property int index
            readonly property var g: ls.segs[index] || ({ s: 0, e: 0, on: true })
            readonly property bool sel: ls.selSeg === index
            x: ls.t2x(g.s) + 1; width: Math.max(0, ls.t2x(g.e) - ls.t2x(g.s) - 2)
            y: ls.px(4); height: parent.height - ls.px(8)
            visible: x + width > -4 && x < audTrack.width + 4
            radius: ls.rc(ls.px(10))
            color: g.on ? (sel ? ls.ga(ls.cPri, 0.14) : ls.ga(ls.cPri, 0.05)) : Qt.rgba(0, 0, 0, ls.light ? 0.08 : 0.2)
            border.width: sel ? 2 : 1
            border.color: g.on ? ls.ga(ls.cPri, sel ? 0.9 : 0.35) : ls.ga(ls.cMuted, sel ? 0.8 : 0.35)
            Row {
                visible: !parent.g.on && parent.width > ls.px(60)
                anchors.centerIn: parent
                spacing: ls.px(4)
                Glyph { text: "content_cut"; size: ls.px(14); color: ls.cMuted; anchors.verticalCenter: parent.verticalCenter }
                Text { text: ls.tx("quitado", "removed") + " · " + (parent.parent.g.e - parent.parent.g.s).toFixed(1) + " s"; font.family: ls.fB; font.pixelSize: ls.px(10.5); color: ls.cMuted; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
    Repeater {
        model: 2
        delegate: Rectangle {
            required property int index
            readonly property real tt: index === 0 ? 0 : ls.dur
            readonly property bool show: ls.segs.length > 0 && (index === 0 ? ls.segs[0].on : ls.segs[ls.segs.length - 1].on)
            visible: show
            x: ls.t2x(tt) - (index === 0 ? 0 : width)
            y: ls.px(4); width: ls.px(6); height: parent.height - ls.px(8)
            radius: ls.rc(ls.px(3))
            color: ls.ga(ls.cPri, 0.7)
        }
    }
    Text {
        anchors.centerIn: parent
        visible: ls.waveLoading || ls.waveErr !== ""
        text: ls.waveLoading ? ls.tx("Analizando el audio…", "Analyzing audio…") : "⚠ " + ls.waveErr
        font.family: ls.fB; font.pixelSize: ls.px(11.5)
        color: ls.waveErr ? ls.cErr : ls.cMuted
    }
    MouseArea {
        id: audMa
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        preventStealing: true
        property int hk: 0
        cursorShape: {
            var _ = hk;
            if (ls.tool === "razor") return Qt.SplitHCursor;
            var h = ls.hitAud(mouseX);
            return h.kind === "body" || h.kind === "none" ? Qt.IBeamCursor : Qt.SizeHorCursor;
        }
        onPressed: (m) => ls.audPress(m, audMa)
        onPositionChanged: (m) => { if (pressed) ls.audMove(m); else hk++; }
        onReleased: ls.audRelease()
        onWheel: (w) => ls.wheel(w, w.x)
    }
}
