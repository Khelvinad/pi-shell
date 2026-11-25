import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "idle-rules.js" as IdleRules

// Idle action: compositor idle + gamepads, held back by media, calls, recording, updates
Scope {
    id: idleSvc
    readonly property int timeoutS: globalState.idleTimeout
    readonly property bool active: globalState.prefsLoaded && timeoutS > 0
    readonly property bool idle: monitorLoader.item ? monitorLoader.item.isIdle : false
    property double quietSinceMs: 0
    property double padMs: 0
    property bool acted: false
    property bool ownsConfirm: false
    property bool diagnose: false
    Connections {
        target: globalState
        function onIdleDiagNonceChanged() { idleSvc.probe(true); }
    }

    readonly property string monitorKey: active + ":" + timeoutS + ":" + globalState.idleRespectInhibitors
    onMonitorKeyChanged: { monitorLoader.active = false; wake(); rebuild.restart(); }
    Timer { id: rebuild; interval: 50; onTriggered: monitorLoader.active = idleSvc.active }

    LazyLoader {
        id: monitorLoader
        active: idleSvc.active
        component: IdleMonitor {
            timeout: Math.max(1, idleSvc.timeoutS)
            respectInhibitors: globalState.idleRespectInhibitors
            onIsIdleChanged: isIdle ? idleSvc.begin() : idleSvc.wake()
        }
    }

    function begin() {
        quietSinceMs = Date.now() - timeoutS * 1000;
        acted = false;
        probe();
    }

    function wake() {
        recheck.stop();
        if (ownsConfirm && globalState.powerConfirmAction !== "") globalState.cancelPowerConfirm();
        ownsConfirm = false;
        acted = false;
        globalState.idleBlocker = "";
    }

    function probe(forDiag) {
        diagnose = !!forDiag;
        if (!probeProc.running) probeProc.running = true;
    }

    Timer {
        id: recheck
        interval: 5000
        repeat: true
        running: idleSvc.active && idleSvc.idle && !idleSvc.acted
        onTriggered: idleSvc.probe()
    }

    Process {
        id: probeProc
        command: ["python3", Qt.resolvedUrl("../scripts/idle_probe.py").toString().replace("file://", "")]
        stdout: StdioCollector { onStreamFinished: idleSvc.evaluate(this.text) }
    }

    Process {
        id: padWatch
        running: idleSvc.active && globalState.idleGamepad
        command: ["setpriv", "--pdeathsig", "TERM", "python3", Qt.resolvedUrl("../scripts/gamepad_watch.py").toString().replace("file://", "")]
        stdout: SplitParser { onRead: (line) => { idleSvc.padMs = Date.now(); } }
    }

    function evaluate(text) {
        var s;
        try { s = JSON.parse(text); } catch (e) { return; }
        var reason = IdleRules.blocker(s, ruleState());
        if (diagnose) { diagnose = false; globalState.idleDiag = IdleRules.summary(s, reason, globalState.musicPlaying); }
        if (!active || !idle || acted) return;
        globalState.idleBlocker = reason;
        var now = Date.now();
        if (reason) { quietSinceMs = now; return; }
        if (now - Math.max(quietSinceMs, padMs) < timeoutS * 1000 - 300) return;
        fire();
    }

    function ruleState() {
        return {
            action: globalState.idleAction,
            fullscreenBlock: globalState.idleFullscreenBlock,
            windowedMedia: globalState.idleWindowedMedia,
            respectInhibitors: globalState.idleRespectInhibitors,
            recording: globalState.recBusy,
            call: globalState.privCamActive || globalState.privMicActive,
            shellMusic: globalState.musicPlaying,
            padRecent: padMs > 0 && Date.now() - padMs < timeoutS * 1000
        };
    }

    function fire() {
        acted = true;
        var a = globalState.idleAction;
        if (a === "lock") {
            if (!globalState.lockScreenActive) { globalState.lockScreenActive = true; globalState.closeAll(); }
        } else if (a === "sleep") {
            globalState.runPowerAction("sleep");
        } else if (a === "shutdown" && globalState.powerConfirmAction === "") {
            ownsConfirm = globalState.powerConfirmEnabled;
            globalState.requestPowerAction("shutdown");
        }
    }
}
