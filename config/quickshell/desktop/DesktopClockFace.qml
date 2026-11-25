import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui/ClockPaint.js" as ClockPaint

Item {
    id: desktopClockFace
    anchors.fill: parent
    readonly property var faceCanvas: clockWidgetFaceCanvas
    Item {
        id: clockWidgetVisual
        anchors.centerIn: parent
        width: parent.width / globalState.clockWidgetScaleDesktop; height: parent.height / globalState.clockWidgetScaleDesktop
        scale: globalState.clockWidgetScaleDesktop

        Canvas {
            readonly property string _palSig: "" + pal.colorOnSurfVar + "|" + pal.colorOnSurface + "|" + pal.primary + "|" + pal.secondaryCont
            on_PalSigChanged: requestPaint()
            id: clockWidgetFaceCanvas
            anchors.centerIn: parent
            width:  clockWidgetVisual.width  * globalState.clockWidgetScaleDesktop
            height: clockWidgetVisual.height * globalState.clockWidgetScaleDesktop
            scale:  1 / globalState.clockWidgetScaleDesktop
            onWidthChanged:  requestPaint()
            onHeightChanged: requestPaint()
            function facePath(ctx, cx, cy, gearR, circle) {
                ctx.beginPath();
                if (circle) {
                    ctx.arc(cx, cy, gearR * 1.02, 0, Math.PI * 2);
                } else {
                    for (var i = 0; i <= 720; i++) {
                        var a = (i / 720) * Math.PI * 2, r = ClockPaint.gearRadius(a, gearR);
                        if (i === 0) ctx.moveTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r);
                        else ctx.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r);
                    }
                }
                ctx.closePath();
            }
            function numbers(ctx, cx, cy, CR, dim) {
                ctx.globalAlpha = dim ? 0.35 : 1.0;
                ctx.fillStyle = pal.colorOnSurface.toString();
                ctx.font = "bold " + Math.round(CR * 0.48) + "px '" + globalState.fontPrimary + "'";
                ctx.textAlign = "center";
                ctx.textBaseline = "middle";
                var nums = [[12, -Math.PI / 2], [3, 0], [6, Math.PI / 2], [9, Math.PI]];
                for (var n = 0; n < nums.length; n++)
                    ctx.fillText("" + nums[n][0], cx + Math.cos(nums[n][1]) * CR * 0.66, cy + Math.sin(nums[n][1]) * CR * 0.66 + CR * 0.03);
                ctx.globalAlpha = 1;
            }
            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                var cx = width / 2, cy = height / 2, gearR = Math.min(width, height) / 2 / 1.02;
                var circle = globalState.clockCircleStyleDesktop, showHands = globalState.clockShowHandsDesktop, showNums = globalState.clockShowNumbersDesktop;
                var bg = (globalState.glassMode ? ga(containerDark(pal.secondaryCont), currentFrameOpacity()) : containerDark(pal.secondaryCont)).toString();
                facePath(ctx, cx, cy, gearR, circle);
                ctx.fillStyle = bg;
                ctx.fill();
                var t = clockWidgetRootDesktop, ang = ClockPaint.angles(t.ch, t.cm, t.cs);
                if (circle) {
                    if (showNums) numbers(ctx, cx, cy, gearR * 1.02, showHands);
                    if (showHands) {
                        ctx.lineCap = "round";
                        ClockPaint.hands(ctx, cx, cy, gearR * 1.02, ang, ClockPaint.CIRCLE_HANDS, [pal.colorOnSurfVar.toString(), pal.primary.toString()]);
                    }
                } else if (showHands) {
                    ctx.globalAlpha = showNums ? 0.35 : 1.0;
                    ClockPaint.hands(ctx, cx, cy, gearR, ang, ClockPaint.GEAR_HANDS, [pal.colorOnSurfVar.toString(), pal.primary.toString()]);
                    ctx.globalAlpha = 1;
                }
            }
            Connections {
                target: globalState
                function onGlassModeChanged() { clockWidgetFaceCanvas.requestPaint(); }
                function onGlassQuickshellOpacityChanged() { clockWidgetFaceCanvas.requestPaint(); }
                function onGlassQuickshellEnabledChanged() { clockWidgetFaceCanvas.requestPaint(); }
                function onClockShowHandsDesktopChanged() { clockWidgetFaceCanvas.requestPaint(); }
                function onClockShowNumbersDesktopChanged() { clockWidgetFaceCanvas.requestPaint(); }
                function onClockCircleStyleDesktopChanged() { clockWidgetFaceCanvas.requestPaint(); }
            }
            Connections {
                target: pal
                function onSurfaceElevatedChanged() { clockWidgetFaceCanvas.requestPaint(); }
            }
            Component.onCompleted: requestPaint()
        }

        Column {
            anchors.centerIn: parent
            spacing: -6
            visible: globalState.clockShowNumbersDesktop && !globalState.clockCircleStyleDesktop
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: {
                    var h = clockWidgetRootDesktop.ch;
                    if (!globalState.clockFormat24h) { if (h === 0) h = 12; }
                    else { h = clockWidgetRootDesktop.ch24; }
                    return (h < 10 ? "0" + h : "" + h);
                }
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(40 * globalState.fontScale); font.weight: Font.Bold
                color: pal.primary
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: {
                    var m = clockWidgetRootDesktop.cm;
                    return (m < 10 ? "0" + m : "" + m);
                }
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(40 * globalState.fontScale); font.weight: Font.Bold
                color: pal.colorOnSurface
            }
        }
    }
}
