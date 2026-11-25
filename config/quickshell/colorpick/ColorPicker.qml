import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../ui"
import "ColorMath.js" as CM

// Screen eyedropper: freezes the focused monitor and picks a pixel from it
Item {
    id: picker
    property bool preparing: false
    property bool active: false
    property bool hideSettings: false
    property string origin: ""
    property string monitor: ""
    property string frozen: ""
    property int nonce: 0
    readonly property string fadeOutPy: "import json,sys\n" +
        "a = {x['name']: x for g in json.load(sys.stdin) for x in (g if isinstance(g, list) else [g]) if isinstance(x, dict)}\n" +
        "s = next((a[k] for k in ('fadeOut', 'fade', 'global') if k in a and a[k].get('overridden')), {'speed': 8, 'enabled': True})\n" +
        "print((s['speed'] * 100 + 120) / 1000 if s.get('enabled', True) else 0.06)\n"

    function start(from) {
        if (globalState.lockScreenActive || preparing || active) return;
        origin = from || "";
        preparing = true;
        hideSettings = origin === "settings";
        monitor = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        freezeDelay.interval = hideSettings ? 60 : 160;
        freezeDelay.restart();
    }
    function cancel() { active = false; preparing = false; hideSettings = false; }
    function finish(hex) {
        colorPalettes.setHex(hex);
        if (origin !== "settings") {
            Quickshell.execDetached(["wl-copy", hex]);
            Quickshell.execDetached(["notify-send", "-a", "qs-colorpick", tr("cp_picked"), hex + "  ·  rgb(" + CM.rgbText(hex) + ")"]);
        }
        cancel();
    }
    function keep(hex) { return colorPalettes.addPreset(hex); }

    Timer { id: freezeDelay; onTriggered: freezeProc.running = true }

    Process {
        id: freezeProc
        property string out: ""
        command: ["bash", "-c",
            "F=\"${XDG_RUNTIME_DIR:-/tmp}/qs-color-freeze.png\"; rm -f \"$F\"\n" +
            "if [ \"$2\" = 1 ]; then sleep \"$(hyprctl animations -j 2>/dev/null | python3 -c \"$3\" 2>/dev/null || echo 0.9)\"; fi\n" +
            "if [ -n \"$1\" ]; then grim -o \"$1\" \"$F\"; else grim \"$F\"; fi\n" +
            "[ -s \"$F\" ] && echo \"$F\"", "qs-color-freeze", picker.monitor, picker.hideSettings ? "1" : "0", picker.fadeOutPy]
        stdout: SplitParser { onRead: (line) => freezeProc.out = line.trim() }
        onRunningChanged: {
            if (running) { out = ""; return; }
            if (!picker.preparing) return;
            picker.preparing = false;
            if (out === "") { picker.cancel(); return; }
            picker.frozen = out;
            picker.nonce += 1;
            picker.active = true;
        }
    }

    WindowLoader { active: picker.active; source: Qt.resolvedUrl("ColorPickWindow.qml") }
}
