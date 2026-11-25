import QtQuick
import Quickshell
import Quickshell.Io

// Builds and caches M3 icon masks (m3icons.py) for new or changed icons; idle in "original" style
Scope {
    id: ais
    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/quickshell/m3icons"
    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/scripts/m3icons.py"
    readonly property bool wanted: globalState.prefsLoaded && globalState.appIconStyle !== "original"
    readonly property string settingsKey: globalState.appIconStroke + "|" + globalState.appIconSymbolic
    property int _lastRegen: 0
    property bool _pending: false

    function jobs() {
        var out = [], seen = {};
        var apps = globalState.appList;
        for (var i = 0; i < apps.length; i++) {
            var a = apps[i];
            if (!a.icon || seen[a.icon]) continue;
            seen[a.icon] = true;
            out.push({ icon: a.icon, name: a.iconName || "", label: a.name || "", cats: a.cats || "" });
        }
        var wc = globalState.windowIconCache;
        for (var cls in wc) {
            var p = wc[cls];
            if (!p || seen[p]) continue;
            seen[p] = true;
            out.push({ icon: p, name: "", label: cls, cats: "" });
        }
        return out;
    }

    function schedule() { if (wanted) debounce.restart(); }
    function run() {
        if (!wanted) return;
        if (gen.running) { _pending = true; return; }
        var force = globalState.m3IconRegen !== _lastRegen;
        _lastRegen = globalState.m3IconRegen;
        gen._jobs = JSON.stringify(jobs());
        gen.command = ["setpriv", "--pdeathsig", "TERM", "nice", "-n", "10", "python3", script,
            "--cache", cacheDir, "--jobs", "-", "--stroke", String(globalState.appIconStroke),
            "--symbolic", globalState.appIconSymbolic ? "1" : "0"].concat(force ? ["--force"] : []);
        globalState.m3IconError = "";
        gen.running = true;
    }

    Timer { id: debounce; interval: 1200; onTriggered: ais.run() }

    onWantedChanged: schedule()
    onSettingsKeyChanged: schedule()
    Connections {
        target: globalState
        function onAppListChanged() { ais.schedule(); }
        function onWindowIconCacheChanged() { ais.schedule(); }
        function onM3IconRegenChanged() { if (ais.wanted) ais.run(); }
    }

    Process {
        id: gen
        property string _jobs: "[]"
        stdinEnabled: true
        stdout: SplitParser {
            onRead: (line) => {
                var p = line.split(" ");
                if (p[0] === "progress") {
                    globalState.m3IconDone = parseInt(p[1]) || 0;
                    globalState.m3IconTotal = parseInt(p[2]) || 0;
                } else if (p[0] === "error") {
                    globalState.m3IconError = line.substring(6);
                }
            }
        }
        onStarted: {
            globalState.m3IconBusy = true;
            write(_jobs);
            stdinEnabled = false;          // closes stdin: the script reads until EOF
        }
        onExited: (code) => {
            stdinEnabled = true;
            globalState.m3IconBusy = false;
            if (code !== 0 && globalState.m3IconError === "") globalState.m3IconError = "m3icons.py exit " + code;
            if (code !== 0) console.warn("AppIconServices:", globalState.m3IconError);
            indexFile.reload();
            if (ais._pending) { ais._pending = false; ais.schedule(); }
        }
    }

    FileView {
        id: indexFile
        path: ais.cacheDir + "/index.json"
        onLoaded: {
            try {
                var d = JSON.parse(text());
                globalState.m3IconIndex = (d && d.icons) ? d.icons : ({});
            } catch (e) { console.warn("AppIconServices: bad index.json", e); }
        }
    }
}
