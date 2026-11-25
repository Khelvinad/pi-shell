import QtQuick
import "../colorpick/ColorMath.js" as CM

// Hue/saturation wheel (red on top, clockwise); brightness dims it through an overlay
Item {
    id: cw
    property real hue: 0
    property real sat: 0
    property real val: 1
    readonly property real r: Math.min(width, height) / 2
    signal moved(real h, real s)
    implicitWidth: 240; implicitHeight: 240

    function pick(x, y) {
        var dx = x - width / 2, dy = y - height / 2;
        var a = Math.atan2(dy, dx) + Math.PI / 2;
        moved(((a / (2 * Math.PI)) % 1 + 1) % 1, Math.min(1, Math.sqrt(dx * dx + dy * dy) / r));
    }

    Canvas {
        id: disc
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d"), cx = width / 2, cy = height / 2, rr = Math.min(cx, cy);
            ctx.reset();
            for (var i = 0; i < 360; i++) {
                var a0 = (i - 0.6) / 180 * Math.PI - Math.PI / 2, a1 = (i + 0.6) / 180 * Math.PI - Math.PI / 2;
                ctx.beginPath(); ctx.moveTo(cx, cy); ctx.arc(cx, cy, rr, a0, a1, false); ctx.closePath();
                ctx.fillStyle = CM.hsvToHex(i / 360, 1, 1); ctx.fill();
            }
            var g = ctx.createRadialGradient(cx, cy, 0, cx, cy, rr);
            g.addColorStop(0, "#FFFFFFFF"); g.addColorStop(1, "#00FFFFFF");
            ctx.beginPath(); ctx.arc(cx, cy, rr, 0, 2 * Math.PI); ctx.fillStyle = g; ctx.fill();
        }
    }
    Rectangle {
        anchors.centerIn: parent
        width: cw.r * 2 + 1; height: width; radius: width / 2
        color: "black"; opacity: 1 - cw.val
    }
    Rectangle {
        readonly property real a: cw.hue * 2 * Math.PI - Math.PI / 2
        x: cw.width / 2 + Math.cos(a) * cw.sat * cw.r - width / 2
        y: cw.height / 2 + Math.sin(a) * cw.sat * cw.r - height / 2
        width: 26; height: 26; radius: 13
        color: CM.hsvToHex(cw.hue, cw.sat, cw.val)
        border.width: 3; border.color: "white"
        Rectangle { anchors.fill: parent; anchors.margins: -1; radius: width / 2; color: "transparent"; border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.45) }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.CrossCursor
        preventStealing: true
        onPressed: (m) => cw.pick(m.x, m.y)
        onPositionChanged: (m) => { if (pressed) cw.pick(m.x, m.y); }
    }
}
