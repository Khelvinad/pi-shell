import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

FocusScope {
    id: pane
    property alias grid: grid
    property alias listBox: listBox
    property alias typeTimer: typeTimer
    property alias crumbBox: pathBar.crumbBox
    property alias list: listBox.list
    property alias millerBox: millerBox
    property alias mlist: millerBox.mlist
    property alias plist: millerBox.plist
    property alias searchField: pathBar.searchField
    readonly property var fm: Window.window
    property var host: null
    property int paneIdx: 0
    readonly property bool active: host ? host.activeIdx === paneIdx : true
    readonly property bool miller: fm.layoutMode === "miller"
    readonly property bool narrow: width < fm.px(640)
    clip: true
    readonly property bool keysFocused: keyCatcher.activeFocus

    property string path: ""
    readonly property bool isTrash: path === "trash://"
    readonly property string parentPath: (path === "" || path === "/" || isTrash) ? "" : fm.dirName(path)
    property var hist: []
    property int histIdx: -1
    property var raw: []
    property var items: []
    property int baseCount: 0
    property bool loading: false
    property real free: -1
    property real total: -1
    property bool writable: true
    property string view: fm.defaultView
    property bool dragging: false

    property var selMap: ({})
    property int selCount: 0
    property real selSize: 0
    property int selVer: 0
    property int cur: -1
    property int anchor: -1
    property string focusAfter: ""
    property var _selAfter: []
    property int _tok: 0
    property string _lastPath: ""
    readonly property var curItem: (cur >= 0 && cur < items.length) ? items[cur] : null
    readonly property var detailEntry: {
        selVer;
        if (selCount > 1) return null;
        if (selCount === 1) {
            for (var i = 0; i < items.length; i++) if (selMap[items[i].p]) return items[i];
            return null;
        }
        return miller ? curItem : null;
    }

    property string query: ""
    property bool deep: false
    property bool filtersOpen: false
    property string fType: "all"
    property string fDate: "any"
    property string fSize: "any"
    readonly property bool filterActive: fType !== "all" || fDate !== "any" || fSize !== "any"
    property var found: []
    property bool searching: false
    property int scanned: 0
    property int searchId: -1
    property bool truncated: false
    readonly property bool deepActive: deep && query.trim().length > 0 && !isTrash

    property var parentItems: []
    property var prevItems: []
    property string prevPath: ""
    property string peekText: ""
    property bool prevLoading: false

    onRawChanged: requeue()
    onFoundChanged: requeue()
    onQueryChanged: { requeue(); if (deep) searchTimer.restart(); }
    onDeepChanged: { if (deep) searchTimer.restart(); else stopSearch(); requeue(); }
    onFTypeChanged: requeue()
    onFDateChanged: requeue()
    onFSizeChanged: requeue()
    onCurItemChanged: schedulePreview()
    onMillerChanged: { if (miller && cur < 0 && items.length) cur = 0; loadParent(); schedulePreview(); Qt.callLater(function () { pane.ensureVisible(pane.cur); }); }
    onPathChanged: fm.updateWatch()

    Connections {
        target: fm
        function onShowHiddenChanged() { pane.requeue(); pane.loadParent(); pane.schedulePreview(); }
        function onSortKeyChanged() { pane.requeue(); }
        function onSortAscChanged() { pane.requeue(); }
        function onFoldersFirstChanged() { pane.requeue(); }
        function onPickFilterIdxChanged() { pane.requeue(); }
        function onDirChanged(p) {
            if (p === pane.path) pane.reload();
            else if (pane.miller && p === pane.parentPath) pane.loadParent();
            else if (pane.miller && p === pane.prevPath) pane.schedulePreview();
        }
    }

    function activate() { if (host) host.activeIdx = paneIdx; focusKeys(); }
    function focusKeys() { keyCatcher.forceActiveFocus(); }
    function editPath() { activate(); crumbBox.startEdit(); }
    function focusSearch() { activate(); searchField.input.forceActiveFocus(); searchField.input.selectAll(); }
    function setView(v) { view = v; fm.defaultView = v; }
    PaneNav { id: nav; fm: pane.fm; pane: pane }
    function collectPaths(s) { return nav.collectPaths(s); }

    function go(p, opts) { return nav.go(p, opts); }
    function reload() { if (path !== "") go(path, { noHist: true, keepQuery: true }); }
    function back() { return nav.back(); }
    function forward() { return nav.forward(); }
    function up() { if (parentPath) go(parentPath, { focus: path }); }
    function openEntry(e) { return nav.openEntry(e); }
    function openTargets() { return nav.openTargets(); }

    function requeue() { Qt.callLater(pane.compute); }
    function activeFlick() { return miller ? mlist : (view === "list" ? list : grid); }
    PaneData { id: paneData; fm: pane.fm; pane: pane }
    function compute() { return paneData.compute(); }
    function resetFilters() { fType = "all"; fDate = "any"; fSize = "any"; }

    Timer { id: searchTimer; interval: 280; onTriggered: pane.startSearch() }
    function startSearch() { return paneData.startSearch(); }
    function stopSearch() { return paneData.stopSearch(); }

    function isSel(p) { return selMap[p] === true; }
    PaneSelection { id: selOps; fm: pane.fm; pane: pane }
    function setSel(m) { return selOps.setSel(m); }
    function selectOnly(i) { return selOps.selectOnly(i); }
    function toggleSel(i) { return selOps.toggleSel(i); }
    function rangeSel(i, additive) { return selOps.rangeSel(i, additive); }
    function selectAll() { return selOps.selectAll(); }
    function clearSel() { if (selCount) setSel({}); }
    function targets() { return selOps.targets(); }
    function targetPaths() { return targets().map(function (e) { return e.p; }); }

    property string typeBuf: ""
    Timer { id: typeTimer; interval: 900; onTriggered: pane.typeBuf = "" }
    function ensureVisible(i) { return selOps.ensureVisible(i); }
    function moveTo(t, shift) { return selOps.moveTo(t, shift); }
    function moveBy(d, shift) { return selOps.moveBy(d, shift); }
    function pageStep() { return selOps.pageStep(); }
    function typeAhead(ch) { return selOps.typeAhead(ch); }
    PaneKeys { id: keys; fm: pane.fm; pane: pane }
    function handleKey(ev) { return keys.handleKey(ev); }

    function loadParent() { return nav.loadParent(); }
    Timer { id: prevTimer; interval: 110; onTriggered: pane.loadPreview() }
    function schedulePreview() { if (miller) prevTimer.restart(); }
    function loadPreview() { return nav.loadPreview(); }

    readonly property var crumbs: {
        if (isTrash) return [{ n: fm.tx("Papelera", "Trash"), p: "trash://", icon: "delete" }];
        if (!path) return [];
        var r = [], base = "", rest = path;
        if (fm.home && (path === fm.home || path.indexOf(fm.home + "/") === 0)) {
            r.push({ n: fm.baseName(fm.home), p: fm.home, icon: "home" });
            base = fm.home;
            rest = path.substring(fm.home.length);
        } else r.push({ n: "", p: "/", icon: "hard_drive" });
        var parts = rest.split("/").filter(function (s) { return s.length > 0; });
        for (var i = 0; i < parts.length; i++) {
            base = base + "/" + parts[i];
            r.push({ n: parts[i], p: base, icon: "" });
        }
        return r;
    }

    readonly property string statusLeft: {
        selVer;
        var n = items.length;
        var s = fm.countLabel(n);
        if (!deepActive && n !== baseCount) s += fm.tx(" de ", " of ") + baseCount;
        if (selCount) s += "  ·  " + selCount + fm.tx(" seleccionados", " selected") + (selSize > 0 ? " (" + fm.fmtSize(selSize) + ")" : "");
        return s;
    }
    readonly property string statusRight: {
        if (deepActive) {
            if (searching) return fm.tx("Buscando… ", "Searching… ") + found.length + fm.tx(" encontrados · ", " found · ") + scanned + fm.tx(" revisados", " scanned");
            return found.length + fm.tx(" resultados", " results") + (truncated ? fm.tx(" (límite alcanzado)", " (limit reached)") : "") + " · " + scanned + fm.tx(" revisados", " scanned");
        }
        if (total > 0) return fm.fmtSize(free) + fm.tx(" libres de ", " free of ") + fm.fmtSize(total);
        return "";
    }

    Item {
        id: keyCatcher
        focus: true
        width: 0
        height: 0
        Keys.onPressed: (ev) => pane.handleKey(ev)
    }

    Rectangle {
        anchors.fill: parent
        radius: fm.rc(18)
        color: pane.host && pane.host.dual && pane.active ? fm.ga(fm.cPrimary, 0.025) : "transparent"
        border.width: pane.host && pane.host.dual ? 1 : 0
        border.color: pane.active ? fm.ga(fm.cPrimary, 0.42) : fm.lineCol
        Behavior on border.color { ColorAnimation { duration: fm.themeSwitching ? 0 : 200 } }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onPressed: (m) => { pane.activate(); m.accepted = false; }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 6

        PanePathBar { id: pathBar; fm: pane.fm; pane: pane }

        PaneFilters { id: filterBar; fm: pane.fm; pane: pane }

        PaneSearchBar { id: searchBar; fm: pane.fm; pane: pane }

        Item {
            id: content
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            DropArea {
                id: bgDrop
                anchors.fill: parent
                enabled: !pane.isTrash && !pane.deepActive && pane.path !== ""
                onEntered: (d) => { if (!d.hasUrls || pane.dragging) d.accepted = false; }
                onDropped: (d) => fm.handleDrop(d, pane.path, bgDrop)
            }
            Rectangle {
                anchors.fill: parent
                radius: fm.rc(16)
                color: "transparent"
                border.width: bgDrop.containsDrag ? 2 : 0
                border.color: fm.ga(fm.cPrimary, 0.6)
            }

            PaneGrid { id: grid; fm: pane.fm; pane: pane }
            WheelCatcher { flick: grid; enabled: grid.visible }

            PaneList { id: listBox; fm: pane.fm; pane: pane }

            PaneMiller { id: millerBox; fm: pane.fm; pane: pane }

            Column {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: pane.miller ? (millerBox.w1 + millerBox.w2 / 2) - content.width / 2 : 0
                spacing: 8
                visible: !pane.loading && pane.items.length === 0 && pane.path !== ""
                Glyph {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: pane.deepActive ? (pane.searching ? "travel_explore" : "search_off")
                        : (pane.query !== "" || pane.filterActive) ? "filter_alt_off"
                        : pane.isTrash ? "delete" : "folder_open"
                    size: fm.px(46)
                    color: fm.ga(fm.cOnSurfVar, 0.32)
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: pane.deepActive ? (pane.searching ? fm.tx("Buscando…", "Searching…") : fm.tx("Sin resultados", "No results"))
                        : (pane.query !== "" || pane.filterActive) ? fm.tx("Nada coincide con el filtro", "Nothing matches the filter")
                        : pane.isTrash ? fm.tx("La papelera está vacía", "Trash is empty") : fm.tx("Carpeta vacía", "Empty folder")
                    font.family: fm.fontB
                    font.pixelSize: fm.px(13)
                    color: fm.cMuted
                }
            }
            Glyph {
                id: spinner
                anchors.centerIn: parent
                visible: pane.loading && loadingShow.ready
                text: "progress_activity"
                size: fm.px(34)
                color: fm.cPrimary
                RotationAnimator on rotation { from: 0; to: 360; duration: 900; loops: Animation.Infinite; running: spinner.visible }
            }
            Timer {
                id: loadingShow
                property bool ready: false
                interval: 260
                running: pane.loading
                onRunningChanged: if (running) ready = false
                onTriggered: ready = true
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: fm.px(20)
            spacing: 8
            Text {
                Layout.fillWidth: true
                text: pane.statusLeft
                elide: Text.ElideRight; RcUi.Marquee {}
                font.family: fm.fontB
                font.pixelSize: fm.px(11)
                color: fm.cMuted
            }
            Text {
                text: pane.statusRight
                elide: Text.ElideLeft; RcUi.Marquee {}
                Layout.maximumWidth: pane.width * 0.6
                font.family: fm.fontB
                font.pixelSize: fm.px(11)
                color: pane.searching ? fm.cPrimary : fm.cMuted
            }
            AppIconBtn {
                visible: pane.searching
                width: fm.px(20); height: fm.px(20); gsize: fm.px(14)
                glyph: "stop_circle"
                tip: fm.tx("Detener búsqueda", "Stop search")
                onClicked: pane.stopSearch()
            }
        }
    }
}
