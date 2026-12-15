import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "i18n/apps.js" as AppStrings
import "appkit"
import "appkit/PathUtil.js" as PathUtil
import "fileexplorer"
import "fileexplorer/FmUtil.js" as FmUtil

AppWindow {
    id: fm
    readonly property var fmRef: fm
    property alias details: body.details
    property alias dlgField: dlgLayer.dlgField
    property alias header: header
    property alias jobsModel: jobsModel
    property alias menuCol: menuLayer.menuCol
    property alias rootBg: rootBg
    property alias tabRep: body.tabRep
    property alias treeModel: treeModel
    property alias tabsModel: tabsModel
    openFlag: "fileExplorerOpen"
    extraKind: "files"
    toastMs: 3800
    // picker title "<dialog title> — Archivos" so the taskbar groups it with the Files app
    title: picking ? pickTitle + " — " + tx("Archivos", "Files") : tx("Archivos", "Files")
    visible: winOpen
    width: 1280
    height: 800
    minimumWidth: 760
    minimumHeight: 480

    onClosing: (close) => { if (fm.picking) fm.pickCancel(); else fm.closeWin(); }
    onVisibleChanged: {
        if (!visible && fm.picking) fm.pickCancel();
        if (!visible && fm.winOpen && !fm.picking) fm.closeWin();
        if (!visible && fm.inst === 0 && gs && gs.textEditorPicking) gs.textEditorPicking = false;
        if (visible && fm.inst === 0 && gs && gs.textEditorPicking)
            Qt.callLater(function () { fm.toast(fm.tx("Elige un archivo para abrirlo en el editor", "Pick a file to open it in the editor")); });
        if (visible) {
            refreshPlaces();
            takeExternalPath();
            Qt.callLater(fm.refocus);
        }
    }

    readonly property string mono:  "monospace"

    // Frame tones shared with Settings / Music: sidebar on the window tone, content in a rounded pane
    function mixc(a, b, t) { if (typeof a === "string") a = Qt.tint(a, "transparent"); if (typeof b === "string") b = Qt.tint(b, "transparent"); return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t); }
    readonly property color m3Cont:    mixc(mixc(cSurface, cOnSurface, light ? 0.045 : 0.06), cPrimary, 0.02)
    readonly property color m3OnSecCont: light ? mixc(cOnSurface, cPrimary, 0.25) : mixc(cOnSurface, cPrimary, 0.15)
    readonly property color m3OnPrimCont: light ? mixc(cPrimary, "#000000", 0.6) : mixc(cPrimary, "#ffffff", 0.55)
    readonly property color m3TerCont: mixc(cSurface, cTertiary, light ? 0.3 : 0.32)
    readonly property color m3OnTerCont: light ? mixc(cTertiary, "#000000", 0.6) : mixc(cTertiary, "#ffffff", 0.55)
    readonly property color bgWindow:  alloySurface(m3Cont)
    readonly property color bgPane:    glass ? ga(cSurface, 0.55) : cSurface
    readonly property color bgSide:    "transparent"
    readonly property real  topH:      px(72)
    readonly property color bgCont:    glass ? ga(cdark(cSecCont), 0.6) : cdark(cSecCont)
    readonly property color bgField:   ga(cOnSurfVar, light ? 0.09 : 0.075)
    readonly property color bgPop:     glass ? ga(cSurfHigh, 0.97) : cSurfHigh
    readonly property color lineCol:   light ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.07)
    readonly property color hovCol:    ga(cOnSurfVar, 0.10)
    readonly property color selCol:    ga(cPrimary, 0.20)
    readonly property color selStrong: ga(cPrimary, 0.34)
    readonly property color trackCol:  ga(cOnSurfVar, light ? 0.12 : 0.10)

    // Backend metadata labels arrive in English; translate the known ones
    FmFormat { id: fmt; fm: fmRef }
    function metaLabel(en) { return fmt.metaLabel(en); }

    function fmtDate(t, full) { return fmt.fmtDate(t, full); }
    function countLabel(n) { return n === 1 ? tx("1 elemento", "1 item") : n + " " + tx("elementos", "items"); }
    function baseName(p) { return p === "trash://" ? tx("Papelera", "Trash") : PathUtil.baseName(p); }
    function dirName(p) { return PathUtil.dirName(p); }
    function stemLen(n, isDir) { return FmUtil.stemLen(n, isDir); }
    function prettyPath(p) { return p === "trash://" ? tx("Papelera", "Trash") : PathUtil.prettyPath(p, home); }
    function expandPath(t, base) {
        t = (t || "").trim();
        if (t === "") return base;
        if (t === "~") return home;
        if (t.indexOf("~/") === 0) return home + t.substring(1);
        if (t.indexOf("file://") === 0) return urlToPath(t);
        if (t.charAt(0) !== "/" && t !== "trash://") return (base === "/" ? "" : base) + "/" + t;
        return t;
    }
    function urlToPath(u) { return FmUtil.urlToPath(u); }
    function mimeFor(paths) {
        return { "text/uri-list": paths.map(fileUrl).join("\r\n") + "\r\n", "text/plain": paths.join("\n") };
    }
    function globRx(g) { return FmUtil.globRx(g); }
    function _nk(e) { return FmUtil._nk(e); }
    function natCmp(x, y) { return FmUtil.natCmp(x, y); }
    function sorter(trash) { return FmUtil.sorter(foldersFirst, sortAsc, sortKey, trash); }
    function nameSorter(x, y) { return FmUtil.nameSorter(x, y); }
    function visibleOnly(list) {
        if (showHidden) return list;
        return list.filter(function (e) { return !e.h; });
    }

    function catIcon(e) { return fmt.catIcon(e); }
    function catColor(c) { return fmt.catColor(c); }
    function catName(c) { return fmt.catName(c); }
    function typeLabel(e) { return fmt.typeLabel(e); }
    function subLabel(e) { return fmt.subLabel(e); }
    function isImage(e) { return FmUtil.isImage(e); }
    function wantsThumb(e) { return e && !e.d && !isRemotePath(e.p) && ((e.c === "video" && tools.ffmpeg) || (e.c === "pdf" && tools.pdftoppm)); }

    property var thumbs: ({})
    property var _thumbPending: ({})
    function thumbFor(e) { return fmt.thumbFor(e); }

    signal dirChanged(string path)

    JsonBackend {
        id: backend
        script: Qt.resolvedUrl("scripts/fm_backend.py")
        routedEvents: ["job", "changed", "devices", "deviceError"]
        onEvent: (o) => {
            if (o.event === "job") fm._jobEvent(o);
            else if (o.event === "devices") fm.devicesEvent(o.added || []);
            else if (o.event === "deviceError") { if (fm.visible) fm.toast(fm.devErrText(o.error, o.name), true); }
            else { fm.dirChanged(o.path); if (o.path === "trash://") fm.refreshPlaces(); }
        }
        onReplied: (id) => fm._jobDone(id)
        onStopped: jobsModel.clear()
        onFailed: (err) => fm.toast(err, true)
    }
    function call(cmd, args, cb, onEv) { return backend.call(cmd, args, cb, onEv); }
    function cancel(id) { backend.cancel(id); }

    ListModel { id: jobsModel }
    function _jobIndex(id) {
        for (var i = 0; i < jobsModel.count; i++) if (jobsModel.get(i).jid === id) return i;
        return -1;
    }
    function _jobEvent(o) { return places._jobEvent(o); }
    function _jobDone(id) { var i = _jobIndex(id); if (i >= 0) jobsModel.remove(i); }
    function jobVerb(k) { return places.jobVerb(k); }

    property string layoutMode: "board"
    property string defaultView: "grid"
    property bool   showHidden: false
    property bool   foldersFirst: true
    property string sortKey: "name"
    property bool   sortAsc: true
    property bool   showDetails: false
    property real   sideW: 232
    property var    favorites: []
    property bool   prefsLoaded: false

    function savePrefs() { if (prefsLoaded) prefsTimer.restart(); }
    Timer {
        id: prefsTimer
        interval: 700
        onTriggered: fm.call("prefs_save", { prefs: {
            layoutMode: fm.layoutMode, defaultView: fm.defaultView, showHidden: fm.showHidden,
            foldersFirst: fm.foldersFirst, sortKey: fm.sortKey, sortAsc: fm.sortAsc,
            showDetails: fm.showDetails, sideW: fm.sideW, favorites: fm.favorites } })
    }
    onLayoutModeChanged: { savePrefs(); updateWatch(); }
    onDefaultViewChanged: savePrefs()
    onShowHiddenChanged: savePrefs()
    onFoldersFirstChanged: savePrefs()
    onSortKeyChanged: savePrefs()
    onSortAscChanged: savePrefs()
    onShowDetailsChanged: savePrefs()
    onSideWChanged: savePrefs()
    onFavoritesChanged: savePrefs()

    property string home: ""
    property var places: []
    property var devices: []
    property var bookmarks: []
    property int trashCount: 0
    property var tools: ({})
    property var placeIcons: ({})
    FmPlaces { id: places; fm: fmRef }
    function refreshPlaces() { return places.refreshPlaces(); }
    Timer { interval: 5000; repeat: true; running: fm.visible; onTriggered: fm.refreshPlaces() }

    function isFavorite(p) {
        for (var i = 0; i < favorites.length; i++) if (favorites[i].p === p) return true;
        return false;
    }
    function addFavorite(p) { return places.addFavorite(p); }
    function removeFavorite(p) { favorites = favorites.filter(function (f) { return f.p !== p; }); }

    ListModel { id: treeModel }
    function treeInit() { return places.treeInit(); }
    function treeToggle(i) { return places.treeToggle(i); }

    ListModel { id: tabsModel }
    property int curTab: 0
    property int _uid: 0
    property var curPage: null
    readonly property var activePane: curPage ? curPage.activePane : null
    property var pendingSel: null

    function openTab(path, focus) { return places.openTab(path, focus); }
    function closeTab(i) { return places.closeTab(i); }
    function cycleTab(d) { return places.cycleTab(d); }
    function navigate(p) { if (activePane) activePane.go(p); }
    function refocus() { if (activePane) activePane.focusKeys(); }

    function takeExternalPath() { return places.takeExternalPath(); }
    function takeExternalSelect(dir) {
        var sel = gs && gs.fileExplorerSelect ? gs.fileExplorerSelect : "";
        if (!sel) return;
        gs.fileExplorerSelect = "";
        pendingSel = { dir: dir, paths: [sel] };
    }

    // Picker mode: file dialog for other apps (state/AppsState filePicks)
    property string pickId: ""
    property string pickJson: ""
    readonly property bool picking: pickId !== ""
    readonly property var pick: {
        if (!picking) return ({});
        try { return JSON.parse(pickJson || "{}") || ({}); } catch (e) { return ({}); }
    }
    readonly property bool pickSave: picking && pick.mode === "save"
    readonly property bool pickDir: picking && !!pick.directory
    readonly property bool pickMulti: picking && !!pick.multiple && !pickSave
    readonly property var pickFilters: picking && pick.filters ? pick.filters : []
    property int pickFilterIdx: 0
    property var pickChoiceVals: ({})
    readonly property var pickRx: {
        var f = pickFilters[pickFilterIdx];
        if (!f || !f.rx || f.rx === ".*") return null;
        try { return new RegExp(f.rx, "i"); } catch (e) { return null; }
    }
    readonly property string pickAppName: {
        var a = picking ? (pick.app || "") : "";
        a = a.replace(/\.desktop$/, "");
        var k = a.lastIndexOf(".");
        return k >= 0 ? a.substring(k + 1) : a;
    }
    readonly property string pickTitle: {
        var t = pick.title || "";
        if (t) return t;
        if (pickSave) return pick.saveFiles ? tx("Guardar en carpeta", "Save into folder") : tx("Guardar archivo", "Save file");
        if (pickDir) return tx("Seleccionar carpeta", "Select folder");
        return pickMulti ? tx("Abrir archivos", "Open files") : tx("Abrir archivo", "Open file");
    }
    readonly property string pickAcceptLabel: pick.accept ? pick.accept
        : pickSave ? tx("Guardar", "Save") : pickDir ? tx("Seleccionar", "Select") : tx("Abrir", "Open")
    property bool _pickSent: false
    function pickPasses(e) {
        if (!picking || e.d) return true;
        if (pickDir) return false;
        return !pickRx || pickRx.test(e.n);
    }
    function pickSend(res) {
        if (_pickSent || !picking) return;
        _pickSent = true;
        extraOpen = false;
        res.filter = pickFilterIdx;
        res.choices = pickChoiceVals;
        if (gs && typeof gs.filePickDone === "function") gs.filePickDone(pickId, res);
    }
    function pickCancel() { pickSend({ response: 1 }); }
    function pickPaths(ps) { if (ps.length) pickSend({ response: 0, paths: ps }); }
    function pickAccept() { return pickBarRef ? pickBarRef.accept() : null; }
    property var pickBarRef: null
    Connections {
        target: fm.gs
        ignoreUnknownSignals: true
        function onFileExplorerPathChanged() { if (fm.visible) fm.takeExternalPath(); }
        function onTextEditorPickingChanged() {
            if (fm.visible && fm.inst === 0 && fm.gs.textEditorPicking) fm.toast(fm.tx("Elige un archivo para abrirlo en el editor", "Pick a file to open it in the editor"));
        }
    }

    Timer {
        id: watchTimer
        interval: 300
        onTriggered: {
            var s = {};
            for (var i = 0; i < tabRep.count; i++) {
                var pg = tabRep.itemAt(i);
                if (pg) pg.collectPaths(s);
            }
            fm.call("watch", { paths: Object.keys(s) });
        }
    }
    function updateWatch() { watchTimer.restart(); }

    property var  clipPaths: []
    property bool clipCut: false
    FmFileOps { id: fileOps; fm: fmRef }
    function setClip(paths, cut) { return fileOps.setClip(paths, cut); }
    function paste(dest) { return fileOps.paste(dest); }

    function inside(child, parent) { return FmUtil.inside(child, parent); }
    function touchedDirs(paths, dest) { return fileOps.touchedDirs(paths, dest); }
    function transfer(paths, dest, move) { return fileOps.transfer(paths, dest, move); }
    function trashPaths(paths) { return fileOps.trashPaths(paths); }
    function deletePaths(paths) { return fileOps.deletePaths(paths); }
    function restoreTrash(entries) { return fileOps.restoreTrash(entries); }
    function purgeTrash(entries) { return fileOps.purgeTrash(entries); }
    function newFolder(dir) { return fileOps.newFolder(dir); }
    function newFile(dir) { return fileOps.newFile(dir); }
    function renamePath(e) { return fileOps.renamePath(e); }
    function compressDlg(paths, dest) { return fileOps.compressDlg(paths, dest); }
    function extract(e, mode) { return fileOps.extract(e, mode); }
    readonly property var textExts: [
        "txt", "text", "md", "markdown", "rst", "org", "adoc", "tex", "log", "nfo", "csv", "tsv",
        "json", "jsonc", "json5", "yaml", "yml", "toml", "ini", "cfg", "conf", "config", "env", "properties",
        "xml", "html", "htm", "xhtml", "svg", "css", "scss", "sass", "less",
        "js", "mjs", "cjs", "jsx", "ts", "tsx", "vue", "svelte", "qml", "qmldir",
        "py", "pyw", "pyi", "rb", "pl", "pm", "php", "lua", "r", "jl", "dart", "go", "rs", "zig", "nim",
        "c", "h", "cc", "cpp", "cxx", "hpp", "hh", "hxx", "m", "mm", "cs", "java", "kt", "kts", "scala", "swift", "gradle",
        "sh", "bash", "zsh", "fish", "ksh", "csh", "ps1", "bat", "cmd", "nix", "cmake", "mk", "make", "ninja",
        "sql", "graphql", "gql", "proto", "diff", "patch", "desktop", "service", "timer", "socket", "rules",
        "srt", "vtt", "sub", "ass", "lrc", "gitignore", "gitattributes", "gitmodules", "editorconfig",
        "lock", "sum", "mod", "list", "rc", "hypr", "kdl", "ron", "el", "vim", "vimrc", "hs", "ml", "ex", "exs", "erl", "clj"]
    readonly property var textNames: ["makefile", "dockerfile", "containerfile", "readme", "license", "licence", "copying",
        "authors", "changelog", "todo", "pkgbuild", "cmakelists.txt", "justfile", "procfile", "vagrantfile", "gemfile", "rakefile"]
    function isTextFile(p, e) { return fileOps.isTextFile(p, e); }
    function hasEditor() { return !!gs && typeof gs.openTextEditor === "function"; }
    function hasMusic() { return !!gs && typeof gs.openMusicPlayer === "function"; }
    function isAudioFile(p) { return FmUtil.isAudioFile(p); }
    function openInEditor(p) { if (hasEditor()) gs.openTextEditor(p); else openWithSystem(p); }
    function openWithSystem(p) { Quickshell.execDetached(["env", "-u", "GALLIUM_THREAD", "-u", "mesa_glthread", "-u", "MALLOC_CONF", "xdg-open", p]); }
    function openFile(p, e) {
        if (picking) { if (!pickSave && !pickDir) pickPaths([p]); else if (pickSave && pickBarRef) pickBarRef.takeName(p); return; }
        return fileOps.openFile(p, e);
    }
    function openTerminal(dir) { Quickshell.execDetached(["env", "-u", "GALLIUM_THREAD", "-u", "mesa_glthread", "-u", "MALLOC_CONF", "sh", "-c", "cd \"$1\" && exec \"${TERMINAL:-kitty}\"", "sh", dir]); }
    function copyText(t) { Quickshell.execDetached(["wl-copy", "--", t]); toast(tx("Copiado al portapapeles", "Copied to clipboard")); }
    function mountDev(dv, thenGo) { return fileOps.mountDev(dv, thenGo); }
    function unmountDev(dv, eject) { return fileOps.unmountDev(dv, eject); }
    function ownDev(dv) { return fileOps.ownDev(dv); }

    // Devices (scripts/fmlib/devices.py: GIO volume monitor, live events)
    function devicesEvent(added) {
        var before = devices.map(function (d) { return d.p; }).filter(function (p) { return !!p; });
        call("places", {}, function (ok, d) {
            if (!ok) return;
            places._applyPlaces(d);
            var now = {};
            devices.forEach(function (x) { if (x.p) now[x.p] = true; });
            // a mount disappeared (pulled out without ejecting, or unmounted elsewhere)
            before.forEach(function (p) { if (p !== "/" && !now[p]) fm.evacuate(p); });
            if (added.length && fm.visible) toast(tx("Conectado: ", "Connected: ") + added.join(", "));
        });
    }
    function evacuate(root) {
        for (var i = 0; i < tabRep.count; i++) { var pg = tabRep.itemAt(i); if (pg) pg.evacuate(root, home); }
    }
    function devName(dv) {
        if (!dv) return "";
        if (dv.kind === "system") return tx("Sistema", "System");
        if (dv.unnamed) return dv.fs ? tx("Volumen ", "") + dv.fs.toUpperCase() + tx("", " volume") : tx("Volumen de ", "") + fmtSize(dv.size || 0) + tx("", " volume");
        return dv.n;
    }
    function devGlyph(dv) {
        return ({ system: "computer", usb: "usb", external: "hard_drive", phone: "smartphone", camera: "photo_camera",
                  optical: "album", network: "lan", internal: "storage" })[dv.kind] || "storage";
    }
    function devErrText(err, name) {
        var e = String(err || "");
        var who = name ? "«" + name + "»: " : "";
        if (e.indexOf("BUSY:") === 0)
            return who + tx("está en uso. Cierra los archivos o programas que lo usan e inténtalo de nuevo.",
                            "is busy. Close the files or apps using it and try again.");
        if (e.indexOf("CANCELLED:") === 0) return tx("Cancelado", "Cancelled");
        if (e.indexOf("LOCKED:") === 0)
            return who + tx("está cifrado; desbloquéalo primero (p. ej. con Discos).", "is encrypted; unlock it first (e.g. with Disks).");
        if (/mtp|libmtp|LIBMTP|Unable to open MTP/i.test(e))
            return who + tx("desbloquea el teléfono y elige «Transferencia de archivos» en la notificación USB.",
                            "unlock the phone and choose “File transfer” in its USB notification.");
        return who + e.replace(/^[A-Z]+:/, "");
    }
    function isRemotePath(p) { return !!p && p.indexOf("/run/user/") === 0 && p.indexOf("/gvfs/") > 0; }

    function handleDrop(d, dest, item) { return fileOps.handleDrop(d, dest, item); }

    property string dlgKind: ""
    property string dlgTitle: ""
    property string dlgText: ""
    property string dlgValue: ""
    property string dlgOk: ""
    property bool   dlgDanger: false
    property int    dlgSelEnd: -1
    property var    dlgCb: null
    property string dlgFormat: "zip"
    property string dlgFormatUsed: "zip"
    function askInput(title, value, ok, cb, selEnd) {
        dlgTitle = title; dlgText = ""; dlgValue = value; dlgOk = ok; dlgDanger = false;
        dlgSelEnd = selEnd === undefined ? -1 : selEnd; dlgCb = cb; dlgKind = "input";
    }
    function askConfirm(title, text, ok, danger, cb) {
        dlgTitle = title; dlgText = text; dlgValue = ""; dlgOk = ok; dlgDanger = danger; dlgCb = cb; dlgKind = "confirm";
    }
    function acceptDlg(v) { return menus.acceptDlg(v); }
    function closeDlg() { dlgKind = ""; dlgCb = null; Qt.callLater(fm.refocus); }

    property var  menuItems: []
    property real menuX: 0
    property real menuY: 0
    property bool menuOpen: false
    FmMenus { id: menus; fm: fmRef }
    function openMenu(items, x, y) { return menus.openMenu(items, x, y); }
    function runMenu(it) { return menus.runMenu(it); }

    function entryMenu(pane, x, y) { return menus.entryMenu(pane, x, y); }
    function bgMenu(pane, x, y) { return menus.bgMenu(pane, x, y); }
    function sortMenu(x, y) { return menus.sortMenu(x, y); }

    Component.onCompleted: {
        if (picking) {
            pickFilterIdx = Math.max(0, Math.min(pickFilters.length - 1, pick.filter || 0));
            var cv = {};
            (pick.choices || []).forEach(function (c) { cv[c.id] = c.value; });
            pickChoiceVals = cv;
        }
        call("prefs_load", {}, function (ok, p) {
            if (ok && p) {
                if (p.layoutMode) fm.layoutMode = p.layoutMode;
                if (p.defaultView) fm.defaultView = p.defaultView;
                if (p.showHidden !== undefined) fm.showHidden = p.showHidden;
                if (p.foldersFirst !== undefined) fm.foldersFirst = p.foldersFirst;
                if (p.sortKey) fm.sortKey = p.sortKey;
                if (p.sortAsc !== undefined) fm.sortAsc = p.sortAsc;
                if (p.showDetails !== undefined) fm.showDetails = p.showDetails;
                if (p.sideW) fm.sideW = p.sideW;
                if (p.favorites) fm.favorites = p.favorites;
            }
            fm.call("places", {}, function (ok2, d) {
                if (ok2 && (!p || !p.favorites)) fm.favorites = (d.bookmarks || []).map(function (b) { return { n: b.n, p: b.p }; });
                fm.prefsLoaded = true;
            });
            if (tabsModel.count === 0) {
                var start = fm.inst === 0 && fm.gs && fm.gs.fileExplorerPath ? fm.gs.fileExplorerPath : "";
                if (fm.inst === 0 && fm.gs && fm.gs.fileExplorerPath) { fm.gs.fileExplorerPath = ""; fm.takeExternalSelect(start); }
                if (fm.picking) {
                    start = fm.pick.folder || "";
                    if (start && fm.pick.name) fm.pendingSel = { dir: start, paths: [start.replace(/\/$/, "") + "/" + fm.pick.name] };
                }
                fm.openTab(start);
            }
        });
        refreshPlaces();
    }

    FmShortcuts { fm: fmRef }

    function wheelScroll(f, w) {
        if (!f) return;
        var dy = w.angleDelta.y !== 0 ? w.angleDelta.y / 120 * wheelStep : w.pixelDelta.y;
        scrollBy(f, -dy);
    }
    readonly property real wheelStep: px(150)
    function scrollBy(f, dy) {
        var maxY = Math.max(f.originY, f.originY + f.contentHeight - f.height);
        f.contentY = Math.max(f.originY, Math.min(maxY, f.contentY + dy));
    }

    function placeMenu(p, x, y, fav) { return menus.placeMenu(p, x, y, fav); }
    function devMenu(dv, x, y) { return menus.devMenu(dv, x, y); }

    Rectangle {
        id: rootBg
        anchors.fill: parent
        color: fm.bgWindow
        border.width: 1
        border.color: fm.ga(fm.cMuted, fm.alloyLine * 0.55)
        Behavior on color { ColorAnimation { duration: fm.themeSwitching ? 0 : 220; easing.type: Easing.OutCubic } }
        clip: true

        FmHeader { id: header; fm: fmRef }

        FmBody { id: body; fm: fmRef }

        JobsPanel { id: jobsPanel; fm: fmRef }

        FmToast { id: toastBox; fm: fmRef }

        FmTip { id: tipBubble; fm: fmRef }

        FmMenu { id: menuLayer; fm: fmRef }
        Connections {
            target: fm
            function onMenuItemsChanged() { menuCol.implicitW = 0; }
        }

        FmDialog { id: dlgLayer; fm: fmRef }
        Connections {
            target: fm
            function onDlgKindChanged() {
                if (fm.dlgKind === "input" || fm.dlgKind === "compress") {
                    dlgField.text = fm.dlgValue;
                    Qt.callLater(function () {
                        dlgField.input.forceActiveFocus();
                        if (fm.dlgSelEnd >= 0) dlgField.input.select(0, fm.dlgSelEnd);
                        else dlgField.input.selectAll();
                    });
                }
            }
        }
        Shortcut {
            sequences: ["Return", "Enter"]
            enabled: fm.dlgKind === "confirm"
            onActivated: fm.acceptDlg("")
        }
    }

}
