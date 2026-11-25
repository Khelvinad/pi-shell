import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../ui/ClockPaint.js" as ClockPaint

Canvas {
    readonly property string _palSig: "" + pal.colorOnSurfVar + "|" + pal.primary + "|" + pal.secondaryCont
    on_PalSigChanged: requestPaint()
    id: analogClockCanvas
    anchors.centerIn: parent

    width:  (clockWidgetItem.clockPeek || clockWidgetItem.clockExpanded) ? clockWidgetItem.width : 240
    height: clockWidgetItem.clockExpanded ? clockWidgetItem.height : ((clockWidgetItem.clockPeek || clockWidgetItem.clockExpanded) ? 224 : 240)
    rotation: (clockWidgetItem.clockPeek || clockWidgetItem.clockExpanded) ? 360 : 0
    Behavior on width    { M3SpringAnim { token: "spatialSlow" } }
    Behavior on height   { M3SpringAnim { token: "spatialSlow" } }
    Behavior on rotation { M3SpringAnim { token: "spatialSlow" } }

    property real shapeT: (clockWidgetItem.clockPeek || clockWidgetItem.clockExpanded) ? 1 : 0
    Behavior on shapeT { M3SpringAnim { token: "spatialSlow"; epsilon: 0.002 } }
    onShapeTChanged: requestPaint()
    onWidthChanged:  requestPaint()
    onHeightChanged: requestPaint()

    property int ch: 0
    property int cm: 0
    property int cs: 0

    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: globalState.calendarMenuOpen && globalState.leftPanelPage === 0
        onTriggered: {
            var d = new Date();
            analogClockCanvas.ch = d.getHours() % 12;
            analogClockCanvas.cm = d.getMinutes();
            analogClockCanvas.cs = d.getSeconds();
            analogClockCanvas.requestPaint();
        }
    }

    Component.onCompleted: {
        var d = new Date();
        ch = d.getHours() % 12;
        cm = d.getMinutes();
        cs = d.getSeconds();
        requestPaint();
    }

    Connections {
        target: globalState
        function onGlassModeChanged() { analogClockCanvas.requestPaint() }
    }

    function morphPath(ctx, cx, cy, gearR, t) {
        var cornerRc = 32, verts = rectVertices(width * 0.5 + cornerRc, height * 0.5 + cornerRc);
        ctx.beginPath();
        for (var i = 0; i <= 720; i++) {
            var a = (i / 720) * Math.PI * 2;
            var r = ClockPaint.gearRadius(a, gearR) * (1 - t) + roundedPolygonRadius(a, verts, cornerRc) * t;
            if (i === 0) ctx.moveTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r);
            else ctx.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r);
        }
        ctx.closePath();
    }
    onPaint: {
        var ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        var cx = width / 2, cy = height / 2, t = shapeT, gearR = Math.min(width, height) * 0.42;
        morphPath(ctx, cx, cy, gearR, t);
        ctx.fillStyle = globalState.glassMode ? ga(containerDark(pal.secondaryCont), 0.6) : containerDark(pal.secondaryCont);
        ctx.fill();
        if (t >= 0.98) return;
        ctx.globalAlpha = 1 - t;
        ClockPaint.hands(ctx, cx, cy, gearR, ClockPaint.angles(ch, cm, cs), ClockPaint.GEAR_HANDS, [pal.colorOnSurfVar, pal.primary]);
        ctx.globalAlpha = 1;
    }
}
