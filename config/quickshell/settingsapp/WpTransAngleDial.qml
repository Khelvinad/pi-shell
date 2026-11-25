import QtQuick

// Drag dial for awww's wipe angle; the arrow shows the travel (0 = right to left, 90 = top to bottom)
Item {
    id: wad
    property real angle: 45
    signal picked(real angle, bool done)
    implicitWidth: 76; implicitHeight: 76
    readonly property real rad: angle * Math.PI / 180
    readonly property real dx: -Math.cos(rad)
    readonly property real dy: Math.sin(rad)

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
        border.width: wadMa.pressed ? 2 : 0
        border.color: pal.primary
    }
    Repeater {
        model: 8
        delegate: Rectangle {
            required property int index
            readonly property real a: index * Math.PI / 4
            width: 4; height: 4; radius: 2
            x: wad.width / 2 + Math.cos(a) * (wad.width / 2 - 8) - 2
            y: wad.height / 2 + Math.sin(a) * (wad.height / 2 - 8) - 2
            color: pal.mutedDeep
        }
    }
    Canvas {
        anchors.fill: parent
        readonly property var dep: [wad.angle, pal.primary]
        onDepChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d"); ctx.reset();
            var c = width / 2, L = c - 14;
            var tx = c + wad.dx * L, ty = c + wad.dy * L;
            ctx.strokeStyle = m3.css(pal.primary); ctx.fillStyle = m3.css(pal.primary);
            ctx.lineWidth = 4; ctx.lineCap = "round";
            ctx.beginPath(); ctx.moveTo(c - wad.dx * L * 0.6, c - wad.dy * L * 0.6); ctx.lineTo(tx, ty); ctx.stroke();
            var px = -wad.dy, py = wad.dx;
            ctx.beginPath();
            ctx.moveTo(tx + wad.dx * 6, ty + wad.dy * 6);
            ctx.lineTo(tx - wad.dx * 6 + px * 7, ty - wad.dy * 6 + py * 7);
            ctx.lineTo(tx - wad.dx * 6 - px * 7, ty - wad.dy * 6 - py * 7);
            ctx.closePath(); ctx.fill();
            ctx.beginPath(); ctx.arc(c, c, 4, 0, 2 * Math.PI); ctx.fill();
        }
    }
    MouseArea {
        id: wadMa
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function pick(mx, my, done) {
            var px = mx - width / 2, py = my - height / 2;
            if (px * px + py * py < 16) return;
            var a = Math.atan2(py, -px) * 180 / Math.PI;
            a = (Math.round(a / 5) * 5 + 360) % 360;
            var near = Math.round(a / 45) * 45;
            if (Math.abs(a - near) <= 5) a = near % 360;
            wad.picked(a, done);
        }
        onPressed: (m) => pick(m.x, m.y, false)
        onPositionChanged: (m) => { if (pressed) pick(m.x, m.y, false); }
        onReleased: (m) => pick(m.x, m.y, true)
    }
}
