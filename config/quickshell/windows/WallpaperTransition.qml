import QtQuick
import Quickshell
import Quickshell.Io

// Wallpaper switch via awww with a wipe between frames; rapid switches stack like awww instead of queueing
Item {
    id: wt
    property Item stage
    property bool liveShown: false
    property bool contentReady: false
    property bool contentBusy: false
    property bool busy: false
    property bool frozen: false
    property bool hideLive: false
    property bool dropScene: false
    property bool fromSent: true
    property var job: null
    property var queued: null
    property var colors: null
    property var pendingWipe: null
    property real t0: 0
    property real stableSince: 0
    property bool sawBusy: false
    property var after: null
    // Job generation and whether the current job's wipe already started (awww is transitioning)
    property int gen: 0
    property bool wiping: false
    readonly property string dir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string fromFile: dir + "/qs-wp-from.bmp"
    // Alternating per job: a replaced job's script may still be about to read its own frame
    readonly property string toFile: dir + "/qs-wp-to-" + (gen % 2) + ".bmp"
    signal freezeRequested()

    // job: { scene, newShown, sceneSwap, apply() -> colors runner, visual(toFile) -> bash, baseline }
    function start(j) {
        if (busy) { stack(j); return; }
        busy = true; job = j; gen++; wiping = false;
        if (!liveShown) { hideLive = true; applyNext(); return; }
        var g = gen;
        grab(fromFile, function () {
            if (g !== wt.gen) return;
            freezeRequested(); frozen = true; hideLive = true;
            fromSent = false;
            fromProc.running = true;
            applyNext();
        });
    }
    // A new switch while one is running (see header)
    function stack(j) {
        if (baselineTimer.running) {
            // The previous one already finished its wipe and shows the live layer: start fresh from it
            baselineTimer.stop();
            Quickshell.execDetached(["awww", "img", job.baseline, "-t", "none"]);
            busy = false; job = null;
            start(j);
            return;
        }
        readyPoll.stop();
        stopRun();
        job = j; gen++;
        colors = null;
        pendingWipe = null;
        hideLive = true;
        wiping = false;
        applyNext();
    }
    function applyNext() {
        if (job.sceneSwap) dropScene = true;
        colors = job.apply();
        dropScene = false;
        // Palette reveal needs the new palette before the wipe, so colors run now, alongside scene loading
        if (job.reveal) { job.revealPrepare(); colors(); colors = null; }
        if (!job.newShown) { wipe(""); return; }
        t0 = Date.now(); stableSince = 0; sawBusy = false;
        readyPoll.start();
    }
    function checkReady() {
        var now = Date.now(), el = now - t0;
        if (contentBusy) sawBusy = true;
        if (!contentReady) stableSince = 0;
        else if (stableSince === 0) stableSince = now;
        var ok = stableSince > 0 && now - stableSince >= 50 && (!job.scene || sawBusy || el > 1500);
        if (!ok && el < 8000) return;
        readyPoll.stop();
        var g = gen, file = toFile;
        grab(file, function () { if (g === wt.gen) wipe(file); });
    }
    function wipe(to) {
        if (colors) { colors(); colors = null; }
        if (!fromSent) { pendingWipe = to; return; }
        frozen = false;
        wiping = true;
        var g = gen;
        var done = function () { if (g === wt.gen) wt.reveal(); };
        if (job.reveal) { job.revealStart(to, done); return; }
        run(["bash", "-c", "printf '%s' \"$1\" > \"$2\" && exec bash \"$2\"", "qs-wptrans", job.visual(to), dir + "/qs-wp-transition.sh"], done);
    }
    function reveal() {
        hideLive = false;
        wiping = false;
        if (job.newShown && job.baseline) baselineTimer.restart();
        else finish();
    }
    function finish() {
        busy = false; job = null;
        if (queued) { var q = queued; queued = null; start(q); }
    }
    function grab(file, cb) {
        if (!stage || !stage.grabToImage(function (r) { r.saveToFile(file); cb(); })) cb();
    }
    // Quickshell reports the stopped process's exit after the new callback is set: it must not run `after`
    property bool _killPending: false
    function run(cmd, cb) {
        stopRun();
        after = cb;
        proc.command = cmd;
        Qt.callLater(function () { proc.running = true; });
    }
    // A replaced job's visual script: stop it and drop its callback
    function stopRun() {
        after = null;
        if (proc.running) { _killPending = true; proc.running = false; }
    }

    Process {
        id: proc
        onExited: {
            if (wt._killPending) { wt._killPending = false; return; }
            if (!wt.after) return;
            var cb = wt.after; wt.after = null; cb();
        }
    }
    Process {
        id: fromProc
        command: ["awww", "img", wt.fromFile, "-t", "none"]
        onRunningChanged: if (!running) {
            wt.fromSent = true;
            if (wt.pendingWipe !== null) { var to = wt.pendingWipe; wt.pendingWipe = null; wt.wipe(to); }
        }
    }
    Timer { id: readyPoll; interval: 16; repeat: true; onTriggered: wt.checkReady() }
    Timer {
        id: baselineTimer
        interval: 180
        onTriggered: {
            Quickshell.execDetached(["awww", "img", wt.job.baseline, "-t", "none"]);
            wt.finish();
        }
    }
}
