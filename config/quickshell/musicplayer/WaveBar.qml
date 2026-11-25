import QtQuick
import QtQuick.Window

Item {
    id: wb
    property var mp: null
    property bool compact: false
    property real dragPct: -1
    readonly property real shownPct: dragPct >= 0 ? dragPct : mp.pct
    Spring { mp: wb.mp; id: wbAmp; token: "effectsDefault"; target: mp.playing && wb.shownPct > 0.02 && wb.shownPct < 0.98 ? 1 : 0 }
    Spring { mp: wb.mp; id: wbHw; token: "spatialFast"; eps: 0.02; target: wbMa.pressed ? 2 : 4 }
    Spring { mp: wb.mp; id: wbHh; token: "spatialFast"; eps: 0.002; target: wbMa.containsMouse || wbMa.pressed ? 1 : 0 }
    Canvas {
        id: wbCanvas
        anchors.fill: parent
        property real pct: wb.shownPct
        property real phase: mp.wavePhase
        property real amp: wbAmp.value
        property real hw: wbHw.value
        property real hh: wbHh.value
        property color active: mp.cPrimary
        property color track: mp.m3SecCont
        onPctChanged: requestPaint()
        onPhaseChanged: requestPaint()
        onAmpChanged: requestPaint()
        onHwChanged: requestPaint()
        onHhChanged: requestPaint()
        onActiveChanged: requestPaint()
        onTrackChanged: requestPaint()
        onWidthChanged: requestPaint()
        function wavySegment(ctx, a, b, cy, A, wl) {
            ctx.strokeStyle = mp.css(active);
            ctx.beginPath();
            for (var x = a; x <= b; x += 1.5) {
                var yy = cy + A * Math.sin(2 * Math.PI * x / wl - phase);
                if (x === a) ctx.moveTo(x, yy); else ctx.lineTo(x, yy);
            }
            ctx.lineTo(b, cy + A * Math.sin(2 * Math.PI * b / wl - phase));
            ctx.stroke();
        }
        function handlePill(ctx, hx, cy, R) {
            var hH = mp.px(wb.compact ? 18 : 28) + mp.px(6) * hh;
            ctx.fillStyle = mp.css(active);
            ctx.beginPath();
            ctx.moveTo(hx - R, cy - hH / 2 + R);
            ctx.arc(hx, cy - hH / 2 + R, R, Math.PI, 0, false);
            ctx.lineTo(hx + R, cy + hH / 2 - R);
            ctx.arc(hx, cy + hH / 2 - R, R, 0, Math.PI, false);
            ctx.closePath();
            ctx.fill();
        }
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var th = mp.px(wb.compact ? 4 : 6), A = mp.px(wb.compact ? 3 : 4) * amp, wl = mp.px(wb.compact ? 40 : 48);
            var cy = height / 2, x0 = th / 2, x1 = width - th / 2;
            var p = Math.max(0, Math.min(1, pct)), hx = x0 + (x1 - x0) * p;
            var hwPx = mp.px(hw), gap = mp.px(5);
            ctx.lineCap = "round";
            ctx.lineWidth = th;
            if (hx - hwPx / 2 - gap - x0 > 0.5) wavySegment(ctx, x0, hx - hwPx / 2 - gap, cy, A, wl);
            var c = hx + hwPx / 2 + gap;
            if (x1 - c > 0.5) {
                ctx.strokeStyle = mp.css(track);
                ctx.beginPath(); ctx.moveTo(c, cy); ctx.lineTo(x1, cy); ctx.stroke();
            }
            if (p < 0.98) {
                ctx.fillStyle = mp.css(active);
                ctx.beginPath(); ctx.arc(x1, cy, th / 2 * 0.75, 0, 2 * Math.PI); ctx.fill();
            }
            handlePill(ctx, hx, cy, hwPx / 2);
        }
    }
    Rectangle {
        visible: wbMa.containsMouse && mp.durSec > 0
        x: Math.max(0, Math.min(wb.width - width, wbMa.mouseX - width / 2))
        y: -height - mp.px(6)
        width: wbTip.implicitWidth + mp.px(20); height: mp.px(32)
        radius: mp.rc(height / 2)
        color: mp.m3InvSurf
        T {
            id: wbTip
            mp: wb.mp
            anchors.centerIn: parent
            role: "labelLarge"
            text: mp.fmtTime(Math.max(0, Math.min(1, (wbMa.mouseX - 4) / Math.max(1, wb.width - 8))) * mp.durSec)
            color: mp.m3InvOnSurf
        }
    }
    MouseArea {
        id: wbMa
        anchors.fill: parent
        anchors.topMargin: -4
        anchors.bottomMargin: -4
        hoverEnabled: true
        enabled: mp.qIndex >= 0
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function at(mx) { return Math.max(0, Math.min(1, (mx - 4) / Math.max(1, wb.width - 8))); }
        onPressed: (m) => { mp.seekDragging = true; wb.dragPct = at(m.x); }
        onPositionChanged: (m) => { if (pressed) wb.dragPct = at(m.x); }
        onReleased: (m) => {
            var p = at(m.x);
            mp.seekDragging = false;
            wb.dragPct = -1;
            mp.seekTo(p * mp.durSec);
        }
        onCanceled: { mp.seekDragging = false; wb.dragPct = -1; }
        onWheel: (w) => { mp.seekBy(w.angleDelta.y > 0 ? 5 : -5); }
    }
}
