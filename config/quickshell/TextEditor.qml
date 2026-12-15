pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "appkit"
import "texteditor"
import "appkit/PathUtil.js" as PathUtil
import "texteditor/TeUtil.js" as TeUtil

AppWindow {
    id: ed
    readonly property var edRef: ed
    property alias docComp: docComp
    property alias stateTimer: stateTimer
    property alias uiMetrics: uiMetrics
    property alias unloadFallback: unloadFallback
    property alias unloadTimer: unloadTimer
    property alias dlgField: dlgLayer.dlgField
    property alias docHost: body.docHost
    property alias findField: body.findField
    property alias header: header
    property alias resultsList: body.resultsList
    property alias rootBg: rootBg
    property alias statusBar: statusBar
    property alias tabBar: tabBar
    property alias tabStrip: tabBar.tabStrip
    property alias welcome: body.welcome
    openFlag: "textEditorOpen"
    extraKind: "editor"
    title: (cur ? (cur.dirty ? "● " : "") + cur.title + " — " : "") + tx("Editor de texto", "Text editor")
    visible: winOpen
    width: 1120
    height: 760
    minimumWidth: 560
    minimumHeight: 360

    onClosing: (close) => { close.accepted = false; ed.requestExit(false); }
    onVisibleChanged: {
        if (!visible && ed.winOpen) ed.closeWin();
        if (visible) {
            exitPending = false;
            takeQueue();
            checkDisk();
            Qt.callLater(ed.refocus);
        }
    }
    onActiveChanged: if (active) checkDisk()

    readonly property string monoFont: gs && gs.fontMono ? gs.fontMono : "monospace"

    readonly property color bgWindow:  alloySurface(cSurface)
    readonly property color bgEditor:  glass ? ga(cdark(cSecCont), 0.6) : cdark(cSecCont)
    readonly property color bgGutter:  light ? Qt.rgba(0, 0, 0, 0.03) : Qt.rgba(0, 0, 0, 0.16)
    readonly property color bgField:   ga(cOnSurfVar, light ? 0.09 : 0.075)
    readonly property color bgPop:     glass ? ga(cSurfHigh, 0.97) : cSurfHigh
    readonly property color lineCol:   light ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.07)
    readonly property color hovCol:    ga(cOnSurfVar, 0.10)
    readonly property color selCol:    ga(cPrimary, 0.20)
    readonly property color trackCol:  ga(cOnSurfVar, light ? 0.12 : 0.10)

    property real zoom: 1.0
    property int  tabSize: 4
    property bool wrap: false
    readonly property real codeSize: Math.max(7, Math.round(13.5 * fs * zoom))
    readonly property real charW: Math.max(1, codeMetrics.advanceWidth / 20)
    readonly property real lineH: Math.max(1, codeFm.height)
    TextMetrics { id: codeMetrics; font.family: ed.monoFont; font.pixelSize: ed.codeSize; text: "MMMMMMMMMMMMMMMMMMMM" }
    FontMetrics { id: codeFm; font.family: ed.monoFont; font.pixelSize: ed.codeSize }
    TextMetrics { id: uiMetrics; font.family: ed.fontB; font.pixelSize: ed.px(12.5); font.weight: Font.Medium }

    property string home: Quickshell.env("HOME") || "/"
    function baseName(p) { return PathUtil.baseName(p); }
    function dirName(p) { return PathUtil.dirName(p); }
    function prettyPath(p) { return PathUtil.prettyPath(p, home); }
    function expandPath(t, base) { return TeUtil.expandPath(t, base, home); }
    function fmtNum(n) { return Number(n).toLocaleString(Qt.locale(lang === "es" ? "es_ES" : "en_US"), "f", 0); }
    function escHtml(s) { return TeUtil.escHtml(s); }
    function fileIcon(p) { return TeUtil.fileIcon(baseName(p)); }
    function copyText(t) { Quickshell.execDetached(["wl-copy", "--", t]); toast(tx("Copiado al portapapeles", "Copied to clipboard")); }
    function openWithSystem(p) { Quickshell.execDetached(["env", "-u", "GALLIUM_THREAD", "-u", "mesa_glthread", "-u", "MALLOC_CONF", "xdg-open", p]); }

    JsonBackend {
        id: backend
        script: Qt.resolvedUrl("scripts/te_backend.py")
        onFailed: (err) => ed.toast(err, true)
    }
    function call(cmd, args, cb) { return backend.call(cmd, args, cb); }

    property var docs: []
    property int curIdx: -1
    readonly property var cur: curIdx >= 0 && curIdx < docs.length ? docs[curIdx] : null
    property var recent: []
    property var closedStack: []
    property int untitledSeq: 0
    property bool stateLoaded: false
    property bool exitPending: false

    onCurChanged: {
        if (cur) Qt.callLater(function () { if (ed.cur) { ed.cur.updateGutter(); tabStrip.positionViewAtIndex(ed.curIdx, ListView.Contain); } });
        if (showSearch) runSearch(false);
        Qt.callLater(ed.refocus);
    }

    Component { id: docComp; Doc {} }

    TabOps { id: tabOps; ed: edRef }
    function newDoc(props) { return tabOps.newDoc(props); }
    function newTab() { return tabOps.newTab(); }
    function activate(i) { return tabOps.activate(i); }
    function cycleTab(dir) { return tabOps.cycleTab(dir); }
    function findDoc(p) { return tabOps.findDoc(p); }
    function moveTab(from, to) { return tabOps.moveTab(from, to); }
    function isBlank(d) { return d && d.untitled && !d.dirty && d.area.length === 0; }

    function openPath(p, opts) { return tabOps.openPath(p, opts); }
    function dropDoc(d) { return tabOps.dropDoc(d); }
    function closeDoc(d, cb, force) { return tabOps.closeDoc(d, cb, force); }
    function closeMany(list, cb) { return tabOps.closeMany(list, cb); }
    function reopenClosed() { return tabOps.reopenClosed(); }

    function takeQueue() { return tabOps.takeQueue(); }
    Connections {
        target: ed.gs
        ignoreUnknownSignals: true
        function onTextEditorReqChanged() {
            if (ed.inst !== 0) return;
            ed.exitPending = false;
            ed.takeQueue();
            if (ed.visible) { ed.raise(); ed.requestActivate(); }
        }
    }

    Connections {
        target: ed.gs
        ignoreUnknownSignals: true
        enabled: ed.inst !== 0
        function onTextEditorPickReqChanged() {
            if (ed.gs.textEditorPickFor !== ed.inst || !ed.gs.textEditorPickPath) return;
            ed.openPath(ed.gs.textEditorPickPath, {});
            if (ed.visible) { ed.raise(); ed.requestActivate(); }
        }
    }

    function addRecent(p) { return tabOps.addRecent(p); }
    function clearRecent() { return tabOps.clearRecent(); }
    function stateObj() { return tabOps.stateObj(); }
    function saveState() { if (stateLoaded && ed.inst === 0) stateTimer.restart(); }
    Timer { id: stateTimer; interval: 800; onTriggered: ed.call("state_save", { state: ed.stateObj() }) }
    onWrapChanged: saveState()
    onZoomChanged: saveState()

    Component.onCompleted: {
        call("home", {}, function (ok, h) { if (ok && h) ed.home = h; });
        call("state_load", {}, function (ok, s) {
            if (ok && s) {
                if (s.recent) ed.recent = s.recent;
                if (s.wrap !== undefined) ed.wrap = s.wrap;
                if (s.zoom) ed.zoom = s.zoom;
                if (s.tabSize) ed.tabSize = s.tabSize;
                var sess = ed.inst === 0 ? (s.session || []) : [];
                for (var i = 0; i < sess.length; i++)
                    ed.openPath(sess[i].p, { background: true, noRecent: true, skipMissing: true, cursor: sess[i].c, y: sess[i].y });
                if (ed.docs.length) ed.curIdx = Math.max(0, Math.min(ed.docs.length - 1, s.cur >= 0 ? s.cur : 0));
            }
            ed.stateLoaded = true;
            ed.takeQueue();
        });
    }

    function noteDirty() {
        var any = false;
        for (var i = 0; i < docs.length; i++) if (docs[i].dirty) { any = true; break; }
        if (ed.inst === 0 && gs && gs.textEditorDirty !== undefined && gs.textEditorDirty !== any) gs.textEditorDirty = any;
    }
    readonly property int dirtyCount: {
        var n = 0;
        for (var i = 0; i < docs.length; i++) if (docs[i].dirty) n++;
        return n;
    }
    FileOps { id: fileOps; ed: edRef }
    function saveDoc(d, cb) { return fileOps.saveDoc(d, cb); }
    function writeDoc(d, path, cb) { return fileOps.writeDoc(d, path, cb); }
    function saveAllThen(cb) { return fileOps.saveAllThen(cb); }
    function saveAll() { return fileOps.saveAll(); }
    function reloadDoc(d) { return fileOps.reloadDoc(d); }

    function checkDisk() { return fileOps.checkDisk(); }
    Timer { interval: 2500; repeat: true; running: ed.visible && ed.docs.length > 0; onTriggered: ed.checkDisk() }

    function openViaExplorer(dir) { return fileOps.openViaExplorer(dir); }
    function showInExplorer(p) { return fileOps.showInExplorer(p); }
    function askOpenPath() { return fileOps.askOpenPath(); }
    function hideWindow() { ed.closeWin(); }
    function requestExit(save) { return fileOps.requestExit(save); }
    function finishExit() { return fileOps.finishExit(); }
    Timer { id: unloadTimer; interval: 50; onTriggered: if (ed.exitPending && ed.gs && !ed.gs.textEditorOpen) ed.gs.textEditorAlive = false }
    Timer { id: unloadFallback; interval: 2000; onTriggered: unloadTimer.start() }

    property bool   showSearch: false
    property bool   replaceMode: false
    property string findText: ""
    property string replaceText: ""
    property bool   findCase: false
    property bool   findWord: false
    property bool   findRegex: false
    property string findError: ""
    property var    results: []
    property int    resultLines: 0
    property bool   focusSearchPending: false
    readonly property int maxMatches: 5000

    SearchOps { id: searchOps; ed: edRef }
    function openSearch(replace) { return searchOps.openSearch(replace); }
    function closeSearch() { return searchOps.closeSearch(); }
    function buildRx(global) { return searchOps.buildRx(global); }
    Timer { id: searchTimer; interval: 110; property bool move: false; onTriggered: { ed.runSearch(move); move = false; } }
    function searchSoon(move) { if (move) searchTimer.move = true; searchTimer.restart(); }
    onFindCaseChanged: searchSoon(true)
    onFindWordChanged: searchSoon(true)
    onFindRegexChanged: searchSoon(true)

    function runSearch(move) { return searchOps.runSearch(move); }
    function gotoMatch(i, keepFocus) { return searchOps.gotoMatch(i, keepFocus); }
    function findNext(dir) { return searchOps.findNext(dir); }
    function replaceOne() { return searchOps.replaceOne(); }
    function replaceAll() { return searchOps.replaceAll(); }

    property string dlgKind: ""
    property string dlgTitle: ""
    property string dlgText: ""
    property string dlgValue: ""
    property string dlgOk: ""
    property bool   dlgDanger: false
    property var    dlgCb: null
    property var    dlgButtons: []
    DialogOps { id: dialogOps; ed: edRef }
    function askInput(title, value, ok, cb) { return dialogOps.askInput(title, value, ok, cb); }
    function askConfirm(title, text, ok, danger, cb) { return dialogOps.askConfirm(title, text, ok, danger, cb); }
    function askChoice(title, text, buttons) { return dialogOps.askChoice(title, text, buttons); }
    function acceptDlg(v) { return dialogOps.acceptDlg(v); }
    function pickChoice(b) { return dialogOps.pickChoice(b); }
    function closeDlg() { return dialogOps.closeDlg(); }

    property var    saDoc: null
    property var    saCb: null
    property string saDir: ""
    property var    saItems: []
    property bool   saHidden: false
    function openSaveAs(d, cb) { return dialogOps.openSaveAs(d, cb); }
    function saGo(p) { return dialogOps.saGo(p); }
    function acceptSaveAs(v) { return dialogOps.acceptSaveAs(v); }
    readonly property var saVisible: saHidden ? saItems : saItems.filter(function (e) { return !e.h; })

    property var  menuItems: []
    property real menuX: 0
    property real menuY: 0
    property real menuW: 0
    property bool menuOpen: false
    property string menuSource: ""
    property var  subItems: []
    property real subX: 0
    property real subAltX: 0
    property real subY: 0
    property real subW: 0
    property bool subOpen: false
    property var  subOwner: null
    MenuOps { id: menuOps; ed: edRef }
    function cleanItems(items) { return menuOps.cleanItems(items); }
    function menuWidth(items, minW) { return menuOps.menuWidth(items, minW); }
    function openMenu(items, x, y, src) { return menuOps.openMenu(items, x, y, src); }
    function openSub(items, item) { return menuOps.openSub(items, item); }
    function closeMenu() { return menuOps.closeMenu(); }
    function runMenu(it) { return menuOps.runMenu(it); }
    function recentItems() { return menuOps.recentItems(); }
    function fileMenu(x, y) { return menuOps.fileMenu(x, y); }
    function tabMenu(d, x, y) { return menuOps.tabMenu(d, x, y); }
    function editMenu(d, x, y) { return menuOps.editMenu(d, x, y); }
    function askGoto() { return menuOps.askGoto(); }

    function refocus() {
        if (dlgKind !== "" || menuOpen) return;
        if (focusSearchPending && showSearch) {
            focusSearchPending = false;
            findField.input.forceActiveFocus();
            findField.input.selectAll();
            return;
        }
        focusSearchPending = false;
        if (cur) cur.area.forceActiveFocus();
        else welcome.forceActiveFocus();
    }

    readonly property bool keysOn: dlgKind === "" && !menuOpen
    TeShortcuts { ed: edRef }
    Repeater {
        model: 9
        delegate: Item {
            required property int index
            Shortcut {
                sequence: "Ctrl+" + (index + 1)
                enabled: ed.keysOn
                onActivated: ed.activate(index === 8 ? ed.docs.length - 1 : index)
            }
        }
    }

    Rectangle {
        id: rootBg
        anchors.fill: parent
        color: ed.bgWindow
        border.width: 1
        border.color: ed.ga(ed.cMuted, ed.alloyLine * 0.55)
        Behavior on color { ColorAnimation { duration: ed.themeSwitching ? 0 : 220; easing.type: Easing.OutCubic } }
        clip: true

        Header { id: header; ed: edRef }

        EdTabBar { id: tabBar; ed: edRef }

        EditorBody { id: body; ed: edRef }

        StatusBar { id: statusBar; ed: edRef }

        Toast { id: toastBox; ed: edRef }

        TipBubble { id: tipBubble; ed: edRef }

        MenuLayer { id: menuLayer; ed: edRef }

        EditorDialog { id: dlgLayer; ed: edRef }
        Connections {
            target: ed
            function onDlgKindChanged() {
                if (ed.dlgKind === "input" || ed.dlgKind === "saveas") {
                    dlgField.text = ed.dlgValue;
                    Qt.callLater(function () {
                        dlgField.input.forceActiveFocus();
                        var v = dlgField.text, k = v.lastIndexOf(".");
                        if (ed.dlgKind === "saveas" && k > 0) dlgField.input.select(0, k);
                        else dlgField.input.selectAll();
                    });
                } else if (ed.dlgKind !== "") Qt.callLater(function () { dlgKeys.forceActiveFocus(); });
            }
        }
        Item {
            id: dlgKeys
            focus: false
            Keys.onReturnPressed: ed.dlgEnter()
            Keys.onEnterPressed: ed.dlgEnter()
        }
    }
    function dlgEnter() { return dialogOps.dlgEnter(); }

}
