import QtQuick

// Scene camera: pan input, soft edges for bounded worlds, sleeping spring, one position per workspace
Item {
    id: cam
    property bool bounded: false
    property real maxX: 0
    property real maxY: 0
    property int workspace: -1
    property bool suspended: false
    property real rawX: 0
    property real rawY: 0
    property real x0: 0
    property real y0: 0
    property real vx: 0
    property real vy: 0
    property var saved: ({})
    readonly property real springW: 18

    function soft(v, m) { return m > 0 ? m * Math.tanh(v / m) : 0; }
    function clampRaw(v, m) { return bounded ? Math.max(-2 * m, Math.min(2 * m, v)) : v; }
    readonly property real targetX: bounded ? soft(rawX, maxX) : rawX
    readonly property real targetY: bounded ? soft(rawY, maxY) : rawY

    function add(dx, dy) {
        rawX = clampRaw(rawX + dx, maxX);
        rawY = clampRaw(rawY + dy, maxY);
    }
    function jump() { x0 = targetX; y0 = targetY; vx = 0; vy = 0; }
    function switchTo(ws) {
        if (workspace >= 0) saved[workspace] = [rawX, rawY];
        workspace = ws;
        var p = saved[ws] || [0, 0];
        rawX = clampRaw(p[0], maxX); rawY = clampRaw(p[1], maxY);
    }
    function settled() {
        return Math.abs(targetX - x0) < 0.25 && Math.abs(targetY - y0) < 0.25 && Math.abs(vx) < 3 && Math.abs(vy) < 3;
    }
    onBoundedChanged: { rawX = clampRaw(rawX, maxX); rawY = clampRaw(rawY, maxY); jump(); }
    onSuspendedChanged: if (!suspended) jump()

    FrameAnimation {
        running: !cam.suspended && !cam.settled()
        onTriggered: {
            var dt = Math.min(Math.max(smoothFrameTime > 0 ? smoothFrameTime : frameTime, 0.001), 0.05);
            var n = Math.max(1, Math.ceil(dt / 0.004)), h = dt / n, w = cam.springW;
            var x = cam.x0, y = cam.y0, vx = cam.vx, vy = cam.vy;
            for (var i = 0; i < n; i++) {
                vx += (w * w * (cam.targetX - x) - 2 * w * vx) * h; x += vx * h;
                vy += (w * w * (cam.targetY - y) - 2 * w * vy) * h; y += vy * h;
            }
            cam.vx = vx; cam.vy = vy; cam.x0 = x; cam.y0 = y;
            if (cam.settled()) cam.jump();
        }
    }
}
