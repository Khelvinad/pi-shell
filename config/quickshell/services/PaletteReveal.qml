import QtQuick
import Quickshell
import Quickshell.Io
import "wp-trans.js" as WpTrans

// Palette reveal coordinator: one clock and awww geometry shared by every RevealLayer's shader
Item {
    id: pr
    visible: false

    // 0 idle, 1 capturing, 2 old palette frozen on screen, 3 front moving
    property int phase: 0
    readonly property bool busy: phase > 0
    // While true, new matugen colors are kept in `pendingColors` instead of being applied
    property bool holding: false
    property var pendingColors: null

    signal captureRequested()
    signal armRequested()
    signal releaseRequested()
    signal compositeRequested()
    signal swapRequested()
    signal snapTimeout()
    // Layers still missing a snapshot: arm/swap wait for them (else the old side would draw transparent)
    property int _pendingLayers: 0
    property int _snapWait: 0
    function layerWait(d) { _pendingLayers = Math.max(0, _pendingLayers + d); }

    // Shader uniforms (screen pixels, y down)
    property real mode: 0
    property real alpha: 0
    property real cx: 0
    property real cy: 0
    property real radius: 0
    property real sn: 0
    property real cs: 1
    property real front: 0
    property real sx: 0
    property real sy: 0
    // Window-local layers: this transition and its eased progress, for WpTrans.localUniforms
    property var ur: null
    property var ucfg: null
    property real ease: 0

    readonly property var _screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    readonly property real dpr: _screen && _screen.devicePixelRatio > 0 ? _screen.devicePixelRatio : 1
    property real screenW: (_screen ? _screen.width : 1920) * dpr
    property real screenH: (_screen ? _screen.height : 1080) * dpr

    property var _r: null
    property var _cfg: null
    property real _fps: 60
    property real _t0: 0
    property real _len: 0
    property var _commit: null
    property var _launch: null

    // Wallpaper switch step 1: hold the next palette while matugen runs; launch() runs awww
    property var _prep: null
    property bool _colorsFinal: false
    property bool _colorsReady: false
    property bool _triggered: false
    function prepare(r, cfg, applyColors, launch, waitTrigger) {
        // A running reveal keeps going; run() will stack the new one on top of it
        holding = true;
        pendingColors = null;
        _colorsFinal = false; _colorsReady = false; _triggered = false; _fromCache = false;
        _prep = { r: r, cfg: cfg, applyColors: applyColors, launch: launch, waitTrigger: !!waitTrigger };
        colorDeadline.restart();
    }
    function setLaunch(launch) { if (_prep) _prep.launch = launch; }
    // Step 2: the color script finished; the next colors read is the final palette
    function colorsDone() {
        if (!_prep) return;
        _colorsFinal = true;
        colorGrace.restart();
    }
    // The wallpaper's palette was already cached: no need to wait for the color script
    property bool _fromCache: false
    function provideColors(colors) {
        if (!_prep || !colors) return;
        pendingColors = colors;
        _fromCache = true;
        _colorsAreReady();
    }
    // colors.json reads count only after this switch's script announced its colors
    function acceptFileColors() { return _colorsFinal && !_fromCache; }
    // Called by applyMatugenColors while holding
    function colorsArrived() { if (_colorsFinal && _prep) _colorsAreReady(); }
    function _colorsAreReady() { colorDeadline.stop(); colorGrace.stop(); _colorsReady = true; _maybeGo(); }
    // Step 3 (waitTrigger only): the wipe may start now
    function trigger() { _triggered = true; _maybeGo(); }
    // Abandon a prepared reveal (the switch was replaced or cancelled): apply held colors normally
    function cancel() {
        colorDeadline.stop(); colorGrace.stop();
        _prep = null;
        if (phase === 0) {
            holding = false;
            if (pendingColors) { var c = pendingColors; pendingColors = null; applyMatugenColors(c); }
        }
    }
    function _maybeGo() {
        if (!_prep || !_colorsReady || (_prep.waitTrigger && !_triggered)) return;
        var p = _prep;
        _prep = null;
        run(p.r, p.cfg, function () {
            pr.holding = false;
            if (pr.pendingColors) {
                var c = pr.pendingColors;
                pr.pendingColors = null;
                // Older color scripts still running must not bring their palette back over this one
                pr.guardColors = JSON.stringify(c);
                guardTimeout.restart();
                pal.instant = true;
                pal._instantTimer.restart();
                p.applyColors(c);
            }
        }, p.launch);
    }
    // Colors never came (matugen failed, file unchanged and unread...): reveal with what there is
    Timer { id: colorGrace; interval: 1500; onTriggered: pr._colorsAreReady() }
    Timer { id: colorDeadline; interval: 8000; onTriggered: pr._colorsAreReady() }

    // Palette committed by the latest reveal (JSON); others are ignored until the latest script ends
    property string guardColors: ""
    // Safety net: never guard longer than any color script can take
    Timer { id: guardTimeout; interval: 15000; onTriggered: pr.guardColors = "" }
    // Launch generation: a late "awww started" answer of a replaced launch is ignored
    property int _gen: 0
    property real _launchAt: 0
    // Measured launch -> awww-accepted latency (ms), smoothed; predicts where awww's front freezes
    property real _launchLatency: 40

    // r: resolved transition, cfg: settings, commit(): applies the palette, launch(started): runs awww
    function run(r, cfg, commit, launch) {
        var local = _nextLocal;
        _nextLocal = false;
        if (phase === 3) { _stack(r, cfg, commit, launch, local); return; }
        // A manual change still waiting for its commit must not be lost: it runs first
        if ((phase === 1 || phase === 2) && _commitLocal && _commit) commit = _chain(_commit, commit);
        _commitLocal = local;
        _r = r; _cfg = cfg; _commit = commit; _launch = launch;
        _gen++;
        if (phase === 2) { _apply({ mode: 0 }); _stepTo(2, 1); return; }   // previous never reached awww: replace it
        if (phase === 1) return;                                           // still capturing: the steps carry on with the new one
        _apply({ mode: 0 });
        phase = 1;
        captureRequested();
        _stepTo(1, 1);   // arm as soon as every snapshot is grabbed (see the stepper)
    }
    // Manual palette change: commit() switches, optional ready() says when the new palette is resolved
    property bool _commitLocal: false
    property bool _nextLocal: false
    property var _ready: null
    property int _readyWait: 0
    function runLocal(r, cfg, commit, ready) {
        var c = function () { pal.instant = true; pal._instantTimer.restart(); commit(); };
        // Before the commit of the running one: both changes go in together, the front is already armed
        if (phase === 1 || phase === 2) {
            _commit = _commit ? _chain(_commit, c) : c;
            if (ready) _ready = _ready ? _and(_ready, ready) : ready;
            return;
        }
        var fps = cfg.fps > 0 ? cfg.fps : (r.type === "simple" ? monitorFps : 0);
        _ready = ready || null;
        _readyWait = 0;
        _nextLocal = true;
        run(r, cfg, c, function (started) { started(fps); });
    }
    function _chain(a, b) { return function () { a(); b(); }; }
    function _and(a, b) { return function () { return a() && b(); }; }
    // Display refresh rate (awww's step rate when the transition fps is "monitor"); only "simple" needs it
    property real monitorFps: 60
    Process {
        running: true
        command: ["bash", "-c", "hyprctl monitors -j 2>/dev/null | jq '[.[] | .refreshRate] | max | floor' 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: { var f = parseInt(this.text); if (f > 0) pr.monitorFps = f; } }
    }

    // Toplevel windows: Wayland hides window positions, so ask Hyprland once per transition
    property var places: []
    signal placesReady()
    function wantPlaces() { if (!placesProc.running) placesProc.running = true; }
    Process {
        id: placesProc
        // $PPID is quickshell itself (bash is its direct child)
        command: ["bash", "-c",
            "M=$(hyprctl monitors -j 2>/dev/null) || exit 0; hyprctl clients -j 2>/dev/null | jq -c --argjson p \"$PPID\" --argjson m \"$M\" --arg s \"$1\" " +
            "'($m | map(select(.name == $s)) | .[0] // $m[0]) as $mon | ($m | map(.activeWorkspace.id, .specialWorkspace.id)) as $act | " +
            "[.[] | select(.pid == $p and .hidden != true and (.workspace.id as $w | $act | index($w))) | " +
            "{t: .title, x: (.at[0] - $mon.x), y: (.at[1] - $mon.y), w: .size[0], h: .size[1]}]'",
            "qs-reveal-places", pr._screen ? pr._screen.name : ""]
        stdout: StdioCollector {
            onStreamFinished: {
                try { pr.places = JSON.parse(this.text || "[]"); } catch (e) { pr.places = []; }
                pr.placesReady();
            }
        }
    }

    // Stack a new reveal on a moving front (see header)
    function _stack(r, cfg, commit, launch, local) {
        clock.running = false; endTimer.stop(); startFallback.stop();
        // freeze our front where awww's will be when it gets the image (manual changes freeze it in place)
        var lead = local ? 0 : 5 / Math.max(30, _fps || monitorFps) * 1000 + _launchLatency;
        var t = (Date.now() + lead - _t0) / 1000;
        _apply(t >= _len ? { mode: 1 } : WpTrans.uniforms(_r, _cfg, t, _fps || 1000, screenW, screenH));
        _ease(t);
        _r = r; _cfg = cfg; _commit = commit; _launch = launch;
        _commitLocal = local;
        _gen++;
        phase = 1;
        compositeRequested();
        _stepTo(4, 1);
    }
    function started(fps, gen) {
        if (phase !== 2 || (gen !== undefined && gen !== _gen)) return;
        if (_launchAt > 0 && !_commitLocal) _launchLatency = 0.7 * _launchLatency + 0.3 * Math.min(400, Date.now() - _launchAt);
        // fps 0 (manual change, "monitor" rate): continuous front, no awww step quantization
        _fps = fps > 0 ? fps : 0;
        _len = WpTrans.length(_r, _cfg, _fps || monitorFps);
        _t0 = Date.now();
        phase = 3;
        startFallback.stop();
        clock.running = true;
        _tick();
    }
    function _apply(u) {
        mode = u.mode; alpha = u.a || 0;
        if (u.cx !== undefined) { cx = u.cx; cy = u.cy; }
        radius = u.rad || 0; sn = u.sn || 0; cs = u.cs === undefined ? 1 : u.cs;
        front = u.front || 0; sx = u.sx || 0; sy = u.sy || 0;
    }
    function _ease(t) {
        if (ur !== _r) ur = _r;
        if (ucfg !== _cfg) ucfg = _cfg;
        ease = (_r && _cfg && _cfg.bezier) ? WpTrans.progress(_r, _cfg, t, _fps || 1000) : 1;
    }
    function _tick() {
        var t = (Date.now() - _t0) / 1000;
        _apply(WpTrans.uniforms(_r, _cfg, t, _fps || 1000, screenW, screenH));
        _ease(t);
        if (t >= _len + 2 / (_fps || monitorFps)) {
            _apply({ mode: 1 });
            clock.running = false;
            endTimer.restart();
        }
    }
    function _finish() {
        clock.running = false;
        stepper.running = false; startFallback.stop(); endTimer.stop();
        releaseRequested();
        _apply({ mode: 1 });
        phase = 0;
        _commit = null; _launch = null; _ready = null; _commitLocal = false;
        _pendingLayers = 0; _snapWait = 0;
    }

    // Steps count rendered frames: freeze once snapshots are grabbed, then switch palette, then start awww
    property int _step: 0
    property int _wait: 0
    function _stepTo(step, frames) { _step = step; _wait = frames; stepper.running = true; }
    FrameAnimation {
        id: stepper
        running: false
        onTriggered: {
            if (--pr._wait > 0) return;
            // Snapshots still being grabbed: give them a few more frames, then go without them
            if ((pr._step === 1 || pr._step === 4) && pr._pendingLayers > 0) {
                if (++pr._snapWait < 12) { pr._wait = 1; return; }
                pr.snapTimeout();
                pr._pendingLayers = 0;
            }
            pr._snapWait = 0;
            running = false;
            if (pr._step === 1) { pr.armRequested(); pr.phase = 2; pr._stepTo(2, 1); }
            // stacked: the on-screen mix is now the "old" texture, everything shows it until awww goes
            else if (pr._step === 4) { pr.swapRequested(); pr._apply({ mode: 0 }); pr.phase = 2; pr._stepTo(2, 1); }
            else if (pr._step === 2) { if (pr._commit) pr._commit(); pr._stepTo(3, 2); }
            else if (pr._step === 3) {
                // Manual preset: hold the old look until its matugen scheme lands (max ~1 s)
                if (pr._ready && !pr._ready() && ++pr._readyWait < 120) {
                    pal.instant = true; pal._instantTimer.restart();
                    pr._stepTo(3, 1);
                    return;
                }
                pr._readyWait = 0;
                startFallback.restart();
                var gen = pr._gen;
                pr._launchAt = Date.now();
                if (pr._launch) pr._launch(function (fps) { pr.started(fps, gen); });
                else pr.started(60, gen);
            }
        }
    }
    // awww never answered: reveal anyway so the UI can't stay frozen
    Timer { id: startFallback; interval: 4000; onTriggered: { pr._launchAt = 0; pr.started(pr._fps); } }
    Timer { id: endTimer; interval: 50; onTriggered: pr._finish() }
    FrameAnimation { id: clock; running: false; onTriggered: pr._tick() }
}
