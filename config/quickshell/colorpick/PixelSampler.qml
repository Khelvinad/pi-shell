import QtQuick
import "ColorMath.js" as CM

// Reads an 11x11 block of `src` around (px, py): `block` row-major ("" outside), `hex` = center
Canvas {
    id: ps
    property string src: ""
    property int px: 0
    property int py: 0
    property int imgW: 1
    property int imgH: 1
    readonly property int n: 11
    property var block: []
    property string hex: "#000000"
    width: n; height: n
    onSrcChanged: if (src !== "") loadImage(src)
    onImageLoaded: requestPaint()
    onPxChanged: requestPaint()
    onPyChanged: requestPaint()
    onPaint: {
        if (src === "" || !isImageLoaded(src)) return;
        var h = (n - 1) / 2, x0 = Math.max(0, px - h), y0 = Math.max(0, py - h);
        var x1 = Math.min(imgW, px + h + 1), y1 = Math.min(imgH, py + h + 1);
        var ctx = getContext("2d");
        ctx.clearRect(0, 0, n, n);
        if (x1 > x0 && y1 > y0) ctx.drawImage(src, x0, y0, x1 - x0, y1 - y0, x0 - (px - h), y0 - (py - h), x1 - x0, y1 - y0);
        var d = ctx.getImageData(0, 0, n, n).data, out = [];
        for (var i = 0; i < n * n; i++) out.push(d[i * 4 + 3] > 0 ? CM.rgbToHex(d[i * 4], d[i * 4 + 1], d[i * 4 + 2]) : "");
        block = out;
        hex = out[(n * n - 1) / 2] || "#000000";
    }
}
