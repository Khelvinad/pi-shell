import QtQuick
import Quickshell.Io

// Weather location picker state: drill-down path, current list, search results, resolve to coordinates
Item {
    id: wl
    property bool ready: false
    property string error: ""
    property var path: []
    property var items: []
    property bool listing: false
    property string query: ""
    property var results: []
    property bool searching: false
    property string resolvingGid: ""
    readonly property string lang: globalState.language
    readonly property string script: "exec python3 \"" + scriptsDir + "/geoloc.py\" \"$@\""

    function run(proc, args) { proc.command = ["bash", "-c", script, "qs-geo"].concat(args); proc.running = true; }
    function ensure() { error = ""; if (!ready && !ensureProc.running) run(ensureProc, ["ensure"]); }
    function open(p) {
        path = p;
        var args = ["list", lang];
        if (p.length > 0) args.push(p[0].cc);
        if (p.length > 1) args.push(p[1].a1);
        listing = true; listProc.running = false; run(listProc, args);
    }
    function enter(it) { if (it.kids) open(path.concat([it])); else pick(it); }
    function setQuery(q) { query = q; if (q.trim().length < 2) { results = []; searching = false; } else { searching = true; searchDebounce.restart(); } }
    function pick(it) {
        resolvingGid = it.gid; error = "";
        resolveProc.item = it; resolveProc.running = false;
        run(resolveProc, ["resolve", lang, it.gid]);
    }
    function parse(text) { try { return JSON.parse(text); } catch (e) { return { ok: false, error: "parse" }; } }

    onLangChanged: if (ready) { open(path.length ? path : []); if (query !== "") setQuery(query); }

    Timer { id: searchDebounce; interval: 280; onTriggered: { searchProc.running = false; wl.run(searchProc, ["search", wl.lang, wl.query]); } }

    Process {
        id: ensureProc
        stdout: StdioCollector {
            onStreamFinished: {
                var r = wl.parse(this.text);
                if (!r.ok) { wl.error = tr("wloc_err_index"); return; }
                wl.ready = true; wl.open([]);
            }
        }
    }
    Process {
        id: listProc
        stdout: StdioCollector {
            onStreamFinished: {
                var r = wl.parse(this.text);
                wl.listing = false;
                if (r.ok) wl.items = r.items;
            }
        }
    }
    Process {
        id: searchProc
        stdout: StdioCollector {
            onStreamFinished: {
                var r = wl.parse(this.text);
                if (!r.ok || r.q !== wl.query) return;
                wl.results = r.items; wl.searching = false;
            }
        }
    }
    Process {
        id: resolveProc
        property var item: null
        stdout: StdioCollector {
            onStreamFinished: {
                var r = wl.parse(this.text), it = resolveProc.item;
                wl.resolvingGid = "";
                if (!r.ok || !it) { wl.error = tr("wloc_err_resolve"); return; }
                globalState.weatherLoc = { gid: it.gid, level: it.level, name: it.name, sub: it.sub, cc: it.cc, a1: it.a1, a2: it.a2, lat: r.lat, lon: r.lon };
                globalState.weatherLocMode = "manual";
                savePrefs();
                globalState.playUiClick();
            }
        }
    }
}
