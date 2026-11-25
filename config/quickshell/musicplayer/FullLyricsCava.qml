import QtQuick
import "../widgets/CavaPaint.js" as CavaPaint

Item {
    id: fsCavaSrc
    property alias fsCavaCv: fsCavaCv
    required property var mp
    required property var lyrFs
    x: -lyrFs.cavaPad
    y: -lyrFs.cavaPad
    width: lyrFs.width + lyrFs.cavaPad * 2
    height: lyrFs.height + lyrFs.cavaPad * 2
    visible: false
    layer.enabled: lyrFs.cavaOn
    layer.smooth: true
    layer.textureSize: Qt.size(Math.max(1, Math.round(width / 16)), Math.max(1, Math.round(height / 16)))
    Canvas {
        id: fsCavaCv
        width: Math.ceil(parent.width / lyrFs.cavaDs)
        height: Math.ceil(parent.height / lyrFs.cavaDs)
        scale: lyrFs.cavaDs
        transformOrigin: Item.TopLeft
        property var smoothVals: []
        property bool wasSilent: false
        property color c1: lyrFs.activeCol
        onC1Changed: { wasSilent = false; requestPaint(); }
        Connections {
            target: mp
            function onFsCavaWavesChanged() { fsCavaCv.wasSilent = false; fsCavaCv.requestPaint(); }
            function onFsCavaHeightChanged() { fsCavaCv.wasSilent = false; fsCavaCv.requestPaint(); }
        }
        onWidthChanged: { wasSilent = false; requestPaint(); }
        onHeightChanged: { wasSilent = false; requestPaint(); }
        Timer {
            interval: Math.round(1000 / Math.max(10, mp.fsCavaFps)); repeat: true
            running: lyrFs.cavaOn && mp.visible
            onTriggered: fsCavaCv.requestPaint()
        }
        function layerPoints(L, sm, W, pad, innerW, baseY, maxH, now) {
            var drift = L.sh * Math.sin(now * 0.45 + L.ph), pts = [];
            for (var k = 0; k <= 48; k++) {
                var xx = k / 48 * W, t = (xx - pad) / innerW;
                var v = sm.length < 2 ? 0 : CavaPaint.valAt(sm, t + drift);
                var swell = Math.sin(t * Math.PI * 2.2 + now * 0.6 * L.sp + L.ph);
                var ripple = (0.025 + v * 0.06) * Math.sin(t * Math.PI * 6 + now * 2 * L.sp + L.ph);
                var lvl = 0.05 + 0.025 * swell + v * 0.92 + ripple;
                pts.push({ x: xx, y: baseY - Math.max(0, Math.min(1, lvl)) * maxH * L.m });
            }
            return pts;
        }
        function paintLayer(ctx, L, pts, baseY, maxH, W, H) {
            var grad = ctx.createLinearGradient(0, baseY - maxH * L.m, 0, H);
            grad.addColorStop(0, CavaPaint.rgba(L.c, L.a));
            grad.addColorStop(0.6, CavaPaint.rgba(L.c, L.a * 0.55));
            grad.addColorStop(1, CavaPaint.rgba(L.c, L.a * 0.35));
            ctx.fillStyle = grad;
            CavaPaint.fillCurve(ctx, pts, W, H);
        }
        onPaint: {
            var ctx = getContext("2d");
            if (!ctx || width <= 0 || height <= 0) return;
            var r = CavaPaint.smooth(mp.fsCava, smoothVals, 0.5, 0.14);
            smoothVals = r.vals;
            if (r.silent && wasSilent && !mp.playing) return;
            wasSilent = r.silent;
            ctx.clearRect(0, 0, width, height);
            var ds = lyrFs.cavaDs, pad = lyrFs.cavaPad / ds, maxH = lyrFs.cavaMaxH / ds;
            var baseY = height - pad, innerW = Math.max(1, width - pad * 2), now = Date.now() / 1000;
            var layers = [
                { c: c1, m: 1.00, ph: 0.0, sp:  1.25, sh:  0.035, a: 0.70 },
                { c: c1, m: 0.78, ph: 2.1, sp: -0.95, sh: -0.045, a: 0.72 },
                { c: c1, m: 0.56, ph: 4.2, sp:  0.75, sh:  0.025, a: 0.78 }
            ].slice(0, Math.max(1, Math.min(3, mp.fsCavaWaves)));
            for (var li = 0; li < layers.length; li++)
                paintLayer(ctx, layers[li], layerPoints(layers[li], r.vals, width, pad, innerW, baseY, maxH, now), baseY, maxH, width, height);
        }
    }
}
