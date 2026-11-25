import QtQuick

Canvas {
    id: ruler
    required property var ls
    width: parent.width; height: ls.rulerH
    property color c1: ls.cVar
    onC1Changed: requestPaint()
    onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        if (ls.dur <= 0) return;
        var steps = [0.1, 0.2, 0.5, 1, 2, 5, 10, 15, 30, 60, 120];
        var major = steps[steps.length - 1];
        for (var i = 0; i < steps.length; i++) if (steps[i] * ls.pps >= ls.px(70)) { major = steps[i]; break; }
        var minor = major / (major === 15 ? 3 : (major === 2 || major === 0.2 || major === 120 ? 4 : 5));
        var t0 = Math.max(0, Math.floor(ls.x2t(0) / minor) * minor), t1 = Math.min(ls.dur, ls.x2t(width));
        ctx.font = Math.round(ls.px(10)) + "px sans-serif";
        for (var t = t0; t <= t1 + 1e-6; t += minor) {
            var x = Math.round(ls.t2x(t)) + 0.5;
            var isMaj = Math.abs(t / major - Math.round(t / major)) < 1e-4;
            ctx.fillStyle = ls.css(c1, isMaj ? 0.55 : 0.22);
            ctx.fillRect(x, height - (isMaj ? ls.px(9) : ls.px(5)), 1, isMaj ? ls.px(9) : ls.px(5));
            if (isMaj) {
                ctx.fillStyle = ls.css(c1, 0.75);
                var lbl = major < 1 ? ls.fmtT(t).replace(/0$/, "") : ls.fmtT(t, false);
                ctx.fillText(lbl, x + 3, height - ls.px(12));
            }
        }
    }
    Connections { target: ls; function onPpsChanged() { ruler.requestPaint(); } function onScrollXChanged() { ruler.requestPaint(); } function onDurChanged() { ruler.requestPaint(); } }
    onWidthChanged: requestPaint()
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: (m) => { ls.forceActiveFocus(); ls.scrubbing = true; ls.seek(ls.x2t(m.x)); }
        onPositionChanged: (m) => { if (pressed) { ls.seek(ls.x2t(m.x)); ls.edgeScroll(m.x); } }
        onReleased: ls.scrubbing = false
    }
}
