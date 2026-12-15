import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../widgets/CavaPaint.js" as CavaPaint

Rectangle {
    id: mediaCavaCard
    property alias cavaCanvas: cavaCanvas
    Layout.fillWidth: true
    Layout.preferredHeight: 140
    radius: m3.cPanel(16)
    color: globalState.alloyGlassEnabled ? ga(pal.alloySurface, globalState.alloyGlassOpacity) : pal.alloySurface
    border.width: 1
    border.color: ga(pal.alloyOutline, globalState.alloyOutlineStrength * 0.65)
    clip: true

    Canvas {
        readonly property string _palSig: "" + pal.primary + "|" + pal.tertiary
        on_PalSigChanged: requestPaint()
        id: cavaCanvas
        anchors.fill: parent
        anchors.margins: 8
        property var cavaData: globalState.cavaBars
        property color walColorA: pal.primary
        property color walColorB: pal.accent
        property color walColorC: pal.error
        onCavaDataChanged: requestPaint()
        onWalColorAChanged: requestPaint()
        onWalColorBChanged: requestPaint()
        onWalColorCChanged: requestPaint()
        onWidthChanged:    requestPaint()
        onHeightChanged:   requestPaint()
        function topRoundedBar(ctx, x, y, barW, maxH, cr) {
            ctx.beginPath();
            ctx.moveTo(x + cr, y);
            ctx.lineTo(x + barW - cr, y);
            ctx.arc(x + barW - cr, y + cr, cr, -Math.PI / 2, 0);
            ctx.lineTo(x + barW, maxH);
            ctx.lineTo(x, maxH);
            ctx.arc(x + cr, y + cr, cr, Math.PI, -Math.PI / 2);
            ctx.closePath();
            ctx.fill();
        }
        function paintBar(ctx, v, x, barW, maxH, rgb) {
            var barH = Math.max(2, v * maxH), y = maxH - barH;
            var grad = ctx.createLinearGradient(x, y, x, maxH);
            grad.addColorStop(0, "rgba(" + rgb + ",0.90)");
            grad.addColorStop(1, "rgba(" + rgb + ",0.10)");
            ctx.fillStyle = grad;
            var cr = Math.min(Math.floor(barW / 2), 3);
            if (cr < 1 || barW < cr * 2) ctx.fillRect(x, y, barW, barH);
            else topRoundedBar(ctx, x, y, barW, maxH, cr);
        }
        onPaint: {
            var ctx = getContext("2d");
            if (!ctx || width <= 0 || height <= 0) return;
            ctx.clearRect(0, 0, width, height);
            var N = globalState.cavaBars.length;
            if (N === 0) return;
            var gap = 2, barW = Math.max(1, (width - (N - 1) * gap) / N);
            var rgb = CavaPaint.hexRgb(cavaCanvas.walColorA).join(",");
            for (var i = 0; i < N; i++)
                paintBar(ctx, globalState.cavaBars[i] || 0, i * (barW + gap), barW, height, rgb);
        }
    }
}
