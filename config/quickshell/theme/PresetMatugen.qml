import QtQuick
import Quickshell.Io

// Runs matugen (fidelity, dry run) per preset seed: current one first, then prewarms the rest
Item {
    id: pm
    property string seed: ""
    property var warm: []
    property var cache: ({})
    property var failed: ({})
    property int rev: 0
    property bool pendingApply: false
    property var _shown: null
    readonly property var scheme: { rev; return cache[seed] || null; }
    readonly property var displayScheme: scheme || (failed[seed] ? null : _shown)
    readonly property bool ready: scheme !== null
    signal schemeReady()
    onSchemeChanged: if (scheme) _shown = scheme

    function _pending(s) { return s !== "" && !cache[s] && !failed[s]; }
    function _next() {
        if (proc.running) return;
        var s = _pending(seed) ? seed : "";
        for (var i = 0; !s && i < warm.length; i++) if (_pending(warm[i])) s = warm[i];
        if (!s) return;
        proc.runSeed = s;
        proc.running = true;
    }
    function settled() { return ready || !!failed[seed]; }
    function _fail(s, why) {
        failed[s] = true;
        console.warn("[preset] matugen failed for", s, why);
        if (s === seed) { rev++; schemeReady(); }
    }
    function _parse(s, text) {
        var d = null;
        try { d = JSON.parse(text); } catch (e) {}
        if (!d || !d.colors) { _fail(s, "no colors"); return; }
        cache[s] = { colors: d.colors, base16: d.base16 || {}, palettes: d.palettes || {} };
        if (s === seed) { rev++; schemeReady(); }
    }
    function _after(s) {
        if (_pending(s)) _fail(s, "no output");
        _next();
    }
    onSeedChanged: _next()
    onWarmChanged: _next()
    Component.onCompleted: _next()

    Process {
        id: proc
        property string runSeed: ""
        command: ["matugen", "color", "hex", runSeed, "--dry-run", "--type", "scheme-fidelity", "-j", "hex"]
        stdout: StdioCollector { onStreamFinished: pm._parse(proc.runSeed, this.text) }
        onRunningChanged: if (!running) Qt.callLater(pm._after, runSeed)
    }
}
