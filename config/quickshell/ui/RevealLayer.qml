import QtQuick
import "../services/wp-trans.js" as WpTrans

// Palette reveal for one surface: the old palette snapshot stays until awww's front passes each pixel
Item {
    id: rl
    // What gets revealed; by default the window's root item, so every child is covered
    property Item target: _root()
    // Target's top-left on the screen, logical px (layer-shell windows anchored top-left are at 0,0)
    property real screenX: 0
    property real screenY: 0
    // Toplevel windows: local transition timed from where Hyprland says the window is (else full span)
    property bool placeByCompositor: false
    // Window on screen in device px at capture, for the timing only
    property var _rect: null
    readonly property var _plan: rl.placeByCompositor && rl.captured && rl.coordinator && rl.coordinator.ur
        ? WpTrans.windowPlan(rl.coordinator.ur, rl.coordinator.screenW, rl.coordinator.screenH, rl._rect) : null
    // Per-frame local uniforms while a moving front (modes 3-5) is on screen; old/new/alpha pass through
    readonly property var _lu: rl._plan && rl.coordinator.mode > 2.5 && rl.target
        ? WpTrans.localUniforms(rl.coordinator.ur, rl._plan, rl.coordinator.ease,
                                rl.target.width * rl.coordinator.dpr, rl.target.height * rl.coordinator.dpr) : null
    readonly property var coordinator: (typeof paletteReveal !== "undefined") ? paletteReveal : null
    property bool captured: false
    width: 0; height: 0

    // The window's content item (the child of Qt's zero-sized QQuickRootItem)
    function _root() { var p = rl; while (p.parent && p.parent.parent) p = p.parent; return p; }

    // Two 1x1 snapshot slots parked off-window, so their grab happens on the capture frame, never empty
    ShaderEffectSource { id: snap0; width: 1; height: 1; live: false; recursive: true; hideSource: false; onScheduledUpdateCompleted: rl._grabbed(0) }
    ShaderEffectSource { id: snap1; width: 1; height: 1; live: false; recursive: true; hideSource: false; onScheduledUpdateCompleted: rl._grabbed(1) }
    property int _cur: 0
    property int _next: -1
    function _slot(i) { return i === 0 ? snap0 : snap1; }
    // Slot whose grab the coordinator is waiting for (-1 none)
    property int _waiting: -1
    function _grab(i, src, rect) {
        var s = _slot(i);
        // Park the 1x1 node outside the window (window coordinates -4,-4)
        var o = rl.mapToItem(null, 0, 0);
        s.x = -o.x - 4; s.y = -o.y - 4;
        if (s.sourceItem !== src) s.sourceItem = src;
        s.sourceRect = rect;
        _wait(i);
        s.scheduleUpdate();
    }
    function _wait(i) {
        if (rl._waiting < 0 && rl.coordinator) rl.coordinator.layerWait(1);
        rl._waiting = i;
    }
    function _grabbed(i) {
        if (rl._waiting !== i) return;
        rl._waiting = -1;
        if (rl.coordinator) rl.coordinator.layerWait(-1);
    }
    function _unwait() { if (rl._waiting >= 0) { rl._waiting = -1; if (rl.coordinator) rl.coordinator.layerWait(-1); } }
    // The coordinator stopped waiting: a snapshot that never arrived must not be shown
    function snapTimeout() {
        if (rl._waiting < 0) return;
        var i = rl._waiting;
        rl._unwait();
        if (i === rl._next) { rl._next = -1; _slot(i).sourceItem = null; }   // keep the current old texture
        else rl.release();                                                    // first capture: sit this one out
    }

    property Component _fx: Component {
        ShaderEffect {
            property var source
            property var oldTex: rl._cur === 0 ? snap0 : snap1
            readonly property var lu: rl._lu
            readonly property var co: rl.coordinator
            property vector2d origin: rl.placeByCompositor ? Qt.vector2d(0, 0) : Qt.vector2d(rl.screenX, rl.screenY)
            property vector2d size: Qt.vector2d(width, height)
            property real dpr: co ? co.dpr : 1
            property real mode: lu ? lu.mode : (co ? co.mode : 1)
            property real alpha: co ? co.alpha : 1
            property vector2d center: lu ? Qt.vector2d(lu.cx, lu.cy) : (co ? Qt.vector2d(co.cx, co.cy) : Qt.vector2d(0, 0))
            property real radius: lu ? lu.rad : (co ? co.radius : 0)
            property real sn: lu ? lu.sn : (co ? co.sn : 0)
            property real cs: lu ? lu.cs : (co ? co.cs : 1)
            property real front: lu ? lu.front : (co ? co.front : 0)
            property real sx: lu ? 0 : (co ? co.sx : 0)
            property real sy: lu ? 0 : (co ? co.sy : 0)
            fragmentShader: Qt.resolvedUrl("shaders/reveal.frag.qsb")
        }
    }

    // The captured window, kept from capture time: never read target.Window.window after it may hide
    property QtObject _win: null

    function capture() {
        var t = rl.target;
        var w = t ? t.Window.window : null;
        if (!t || !t.visible || t.width <= 0 || t.height <= 0 || !w || !w.visible) return;
        rl._win = w;
        if (rl.placeByCompositor) rl.coordinator.wantPlaces();
        rl.captured = true;
        rl._rect = null;
        _grab(rl._cur, t, Qt.rect(0, 0, 0, 0));
    }
    // Interrupted transition: the target's area of its parent holds the composited on-screen output
    function captureComposite() {
        if (!rl.captured || !rl.target || !rl.target.parent) return;
        var i = 1 - rl._cur, t = rl.target;
        rl._next = i;
        _grab(i, t.parent, Qt.rect(t.x, t.y, t.width, t.height));
    }
    // The composite becomes the "old" texture; the previous one is dropped
    function swapComposite() {
        if (rl._next < 0 || rl._waiting === rl._next) return;
        var prev = _slot(rl._cur);
        rl._cur = rl._next;
        rl._next = -1;
        prev.sourceItem = null;
    }
    function arm() {
        if (!rl.captured) return;
        rl.target.layer.effect = rl._fx;
        rl.target.layer.enabled = true;
    }
    function release() {
        if (!rl.captured) return;
        rl.captured = false;
        rl._unwait();
        rl._win = null;
        rl._rect = null;
        if (rl.target) {
            rl.target.layer.enabled = false;
            rl.target.layer.effect = null;
        }
        snap0.sourceItem = null;
        snap1.sourceItem = null;
        rl._cur = 0;
        rl._next = -1;
    }
    // Drop the snapshot as soon as the window hides, or Qt crashes on the freed window (derefWindow)
    Connections {
        target: rl._win
        function onVisibleChanged() { if (rl._win && !rl._win.visible) rl.release(); }
    }

    function _place() {
        if (!rl.captured || !rl.placeByCompositor || !rl._win) return;
        // Hyprland answered after the front already reached the windows: keep the full-span timing, no jump
        if (rl.coordinator.phase === 3 && rl.coordinator.mode > 2.5) return;
        var ps = rl.coordinator.places || [], w = rl._win;
        for (var i = 0; i < ps.length; i++) {
            var p = ps[i];
            if (p.t === w.title && Math.abs(p.w - w.width) <= 2 && Math.abs(p.h - w.height) <= 2) {
                var d = rl.coordinator.dpr;
                rl._rect = { x: p.x * d, y: p.y * d, w: p.w * d, h: p.h * d };
                return;
            }
        }
        rl._rect = null;
    }

    Connections {
        target: rl.coordinator
        function onPlacesReady() { rl._place(); }
        function onCaptureRequested() { rl.capture(); }
        function onArmRequested() { rl.arm(); }
        function onReleaseRequested() { rl.release(); }
        function onCompositeRequested() { rl.captureComposite(); }
        function onSwapRequested() { rl.swapComposite(); }
        function onSnapTimeout() { rl.snapTimeout(); }
    }
}
