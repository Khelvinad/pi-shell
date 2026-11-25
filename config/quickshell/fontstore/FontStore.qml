import QtQuick
import Quickshell
import Quickshell.Io

// Text-font search and installs (pacman + AUR); added families feed globalState.userFonts (user-fonts.json)
Item {
    id: fs
    property string source: "all"
    property var results: []
    property int total: 0
    property string aurError: ""
    property bool searching: false
    property bool searched: false
    property string busyPkg: ""
    property string busyAction: ""
    property string logLine: ""
    property string notice: ""
    property bool noticeErr: false
    property var pkgFamilies: ({})
    property string expandedPkg: ""
    property var storePkgs: []
    property var loadFiles: []
    property bool loaded: false
    property string _pending: ""
    property string _lastQuery: ""
    readonly property string py: "exec python3 -I \"" + scriptsDir + "/fontstore.py\" \"$@\""

    function keyOf(family) { return "u:" + family; }
    function hasFamily(family) { return globalState.userFonts.some(function (u) { return u.family === family; }); }
    function isStorePkg(pkg) { return storePkgs.indexOf(pkg) >= 0; }

    function search(q, src) {
        if (src) source = src;
        _pending = q;
        if (searchProc.running) return;
        _lastQuery = q;
        searching = true;
        searchProc.command = ["bash", "-c", py, "qs-fonts", "search", q, source];
        searchProc.running = true;
    }
    function refresh() { search(_lastQuery); }

    function _say(text, err) { notice = text; noticeErr = !!err; noticeTimer.restart(); }
    function _markInstalled(pkg, on) {
        results = results.map(function (r) { return r.name === pkg ? Object.assign({}, r, { installed: on }) : r; });
    }

    function install(item) {
        if (busyPkg !== "") return;
        busyPkg = item.name; busyAction = "install"; logLine = "";
        actionProc.command = ["bash", "-c", py, "qs-fonts", "install", item.repo === "aur" ? "aur" : "repo", item.name];
        actionProc.running = true;
    }
    function uninstall(pkg) {
        if (busyPkg !== "" || !isStorePkg(pkg)) return;
        busyPkg = pkg; busyAction = "remove"; logLine = "";
        actionProc.command = ["bash", "-c", py, "qs-fonts", "remove", pkg];
        actionProc.running = true;
    }
    function loadFamilies(pkg) {
        if (famProc.running || pkgFamilies[pkg]) return;
        famProc.command = ["bash", "-c", py, "qs-fonts", "families", pkg];
        famProc.running = true;
    }

    function addFamily(pkg, repo, fam) {
        if (hasFamily(fam.family)) return;
        globalState.userFonts = globalState.userFonts.concat([{ key: keyOf(fam.family), family: fam.family, pkg: pkg, repo: repo, files: fam.files, mono: !!fam.mono }]);
        if (Qt.fontFamilies().indexOf(fam.family) < 0) loadFiles = loadFiles.concat(fam.files.slice(0, 24));
        _persist();
    }
    function removeFamily(key) {
        var used = false;
        ["fontPrimaryKey", "fontSecondaryKey"].forEach(function (k) { if (globalState[k] === key) { globalState[k] = "google"; used = true; } });
        if (globalState.lockClockFontKey === key) { globalState.lockClockFontKey = "primary"; used = true; }
        globalState.userFonts = globalState.userFonts.filter(function (u) { return u.key !== key; });
        _persist();
        if (used) savePrefs();
    }
    function _dropPkg(pkg) {
        globalState.userFonts.filter(function (u) { return u.pkg === pkg; }).forEach(function (u) { removeFamily(u.key); });
        storePkgs = storePkgs.filter(function (p) { return p !== pkg; });
        var m = Object.assign({}, pkgFamilies); delete m[pkg]; pkgFamilies = m;
        _persist();
    }

    function _onInstalled(r) {
        var repo = (results.filter(function (x) { return x.name === r.pkg; })[0] || {}).repo || "";
        if (!r.ok) { _say(tr("fst_failed").arg(r.pkg) + (r.error ? " — " + r.error : ""), true); return; }
        _markInstalled(r.pkg, true);
        if (!isStorePkg(r.pkg)) storePkgs = storePkgs.concat([r.pkg]);
        var m = Object.assign({}, pkgFamilies); m[r.pkg] = r.families; pkgFamilies = m;
        expandedPkg = r.pkg;
        if (r.families.length === 0) { _say(tr("fst_no_text"), true); _persist(); return; }
        if (r.families.length <= 3) r.families.forEach(function (f) { addFamily(r.pkg, repo, f); });
        _say(tr("fst_installed_ok").arg(r.pkg), false);
        _persist();
    }
    function _onRemoved(r) {
        if (!r.ok) { _say(tr("fst_remove_failed").arg(r.pkg) + (r.error ? " — " + r.error : ""), true); return; }
        _markInstalled(r.pkg, false);
        _dropPkg(r.pkg);
        _say(tr("fst_removed_ok").arg(r.pkg), false);
    }

    function _persist() { if (loaded) saveDebounce.restart(); }
    function _load() {
        try {
            var t = file.text();
            var d = t && t.trim() ? JSON.parse(t) : {};
            var fonts = (Array.isArray(d.fonts) ? d.fonts : []).filter(function (u) { return u && typeof u.family === "string" && u.family !== ""; });
            globalState.userFonts = fonts.map(function (u) { return Object.assign({}, u, { key: keyOf(u.family), files: u.files || [] }); });
            storePkgs = Array.isArray(d.storePkgs) ? d.storePkgs : [];
            var fams = Qt.fontFamilies(), files = [];
            globalState.userFonts.forEach(function (u) { if (fams.indexOf(u.family) < 0) files = files.concat(u.files.slice(0, 24)); });
            loadFiles = files;
        } catch (e) { console.warn("[fontstore] user-fonts.json unreadable:", e); }
        loaded = true;
    }

    Timer { id: noticeTimer; interval: fs.noticeErr ? 15000 : 6000; onTriggered: fs.notice = "" }
    Timer {
        id: saveDebounce
        interval: 300
        onTriggered: file.setText(JSON.stringify({ version: 1, fonts: globalState.userFonts, storePkgs: fs.storePkgs }, null, 1))
    }

    Process {
        id: searchProc
        stdout: StdioCollector {
            onStreamFinished: {
                var d = null;
                try { d = JSON.parse(this.text); } catch (e) {}
                fs.searching = false;
                fs.searched = true;
                if (d) { fs.results = d.results || []; fs.total = d.total || 0; fs.aurError = d.aurError || ""; }
                if (fs._pending !== fs._lastQuery) fs.search(fs._pending);
            }
        }
    }
    Process {
        id: famProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var d = JSON.parse(this.text);
                    var m = Object.assign({}, fs.pkgFamilies); m[d.pkg] = d.families || []; fs.pkgFamilies = m;
                } catch (e) {}
            }
        }
    }
    Process {
        id: actionProc
        stdout: SplitParser {
            onRead: (line) => {
                if (line.indexOf("LOG ") === 0) { fs.logLine = line.substr(4); return; }
                if (line.indexOf("RESULT ") !== 0) return;
                var r = null;
                try { r = JSON.parse(line.substr(7)); } catch (e) { return; }
                if (fs.busyAction === "install") fs._onInstalled(r); else fs._onRemoved(r);
            }
        }
        onExited: { fs.busyPkg = ""; fs.busyAction = ""; fs.logLine = ""; }
    }

    Instantiator {
        model: fs.loadFiles
        delegate: FontLoader {
            required property string modelData
            source: "file://" + modelData.split("/").map(encodeURIComponent).join("/")
            onStatusChanged: if (status === FontLoader.Ready) globalState.fontDbRev += 1
        }
    }

    FileView {
        id: file
        path: Quickshell.shellDir + "/user-fonts.json"
        blockLoading: true
        atomicWrites: true
        printErrors: false
    }
    Component.onCompleted: _load()
}
