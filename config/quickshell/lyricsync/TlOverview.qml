import QtQuick

Item {
    id: ovBox
    required property var ls
    required property var tl
    x: ls.px(10); y: ls.rulerH + ls.trackH * 2 + ls.px(8) + ls.px(4)
    width: tl.width - ls.px(20); height: ls.ovH
    Canvas {
        id: ov
        anchors.fill: parent
        property color c1: ls.cPri
        property color c2: ls.cVar
        onC1Changed: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var W = width, H = height, D = ls.dur;
            if (D <= 0) return;
            var k = W / D, P = ls.peaks, r = ls.peakRate, S = ls.segs;
            var wh = H * 0.55, mid = wh / 2 + 1;
            ctx.fillStyle = ls.css(c2, 0.35);
            if (P.length) {
                for (var x = 0; x < W; x++) {
                    var i0 = Math.floor(x / k * r), i1 = Math.max(i0 + 1, Math.floor((x + 1) / k * r)), m = 0;
                    for (var i = i0; i < i1 && i < P.length; i++) if (P[i] > m) m = P[i];
                    var h = Math.max(0.5, m * wh / 2);
                    ctx.fillRect(x, mid - h, 1, h * 2);
                }
            }
            for (i = 0; i < S.length; i++) if (!S[i].on) { ctx.fillStyle = "rgba(0,0,0,0.35)"; ctx.fillRect(S[i].s * k, 0, (S[i].e - S[i].s) * k, H); }
            ctx.fillStyle = ls.css(c1, 0.7);
            var B = ls.blocks;
            for (i = 0; i < B.length; i++) {
                var bx = B[i].lines[0].t * k, bw = Math.max(1.5, (B[i].end - B[i].lines[0].t) * k - 1);
                ctx.fillRect(bx, H * 0.66, bw, H * 0.24);
            }
            var vx = ls.scrollX / ls.pps * k, vw = Math.min(W, ls.viewW / ls.pps * k);
            ctx.strokeStyle = ls.css(c1, 0.9);
            ctx.lineWidth = 1.5;
            ctx.strokeRect(Math.max(0.75, vx), 0.75, Math.min(vw, W - 1.5), H - 1.5);
            ctx.fillStyle = ls.css(c1, 0.08);
            ctx.fillRect(vx, 0, vw, H);
        }
        Connections {
            target: ls
            function onPpsChanged() { ov.requestPaint(); }
            function onScrollXChanged() { ov.requestPaint(); }
            function onPeaksChanged() { ov.requestPaint(); }
            function onSegsChanged() { ov.requestPaint(); }
            function onBlocksChanged() { ov.requestPaint(); }
            function onViewWChanged() { ov.requestPaint(); }
        }
        onWidthChanged: requestPaint()
    }
    Rectangle {
        x: ls.dur > 0 ? Math.round(ls.playT / ls.dur * ov.width) : 0
        width: 2; height: parent.height
        color: ls.cTer
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function go(x) { if (ls.dur > 0) ls.scrollX = ls.clampScroll(x / width * ls.dur * ls.pps - ls.viewW / 2); }
        onPressed: (m) => { ls.forceActiveFocus(); go(m.x); }
        onPositionChanged: (m) => { if (pressed) go(m.x); }
        onDoubleClicked: (m) => ls.seek(m.x / width * ls.dur)
        onWheel: (w) => ls.wheel(w, ls.viewW / 2)
    }
}
