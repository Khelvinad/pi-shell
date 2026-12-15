import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Io
import "appkit"
import "gallery"
import "gallery/GalleryLib.js" as Lib

AppWindow {
    id: gal
    readonly property var galRef: gal
    property alias keyCatcher: keyCatcher
    property alias rescanDebounce: rescanDebounce
    property alias thumbFlush: thumbFlush
    property alias filterBtn: header.filterBtn
    property alias gridView: content.gridView
    property alias header: header
    property alias iePage: imgEditor.iePage
    property alias ieTextInput: imgEditor.ieTextInput
    property alias navBar: navBar
    property alias rootBg: rootBg
    property alias vePlayer: vePlayer
    property alias veVideo: vidEditor.veVideo
    property alias viewAudio: viewAudio
    property alias viewPlayer: viewPlayer
    property alias viewVideo: viewer.viewVideo
    openFlag: "galleryOpen"
    extraKind: "gallery"
    toastMs: 3200
    title: tx("Galería", "Gallery")
    visible: winOpen
    width: 1200
    height: 820
    minimumWidth: 640
    minimumHeight: 460

    onClosing: (close) => { gal.closeWin(); }
    onVisibleChanged: {
        if (!visible) {
            if (gal.winOpen) gal.closeWin();
            viewPlayer.pause();
            vePlayer.pause();
            return;
        }
        if (!scannedOnce && !scanning) rescan();
        Qt.callLater(function () { keyCatcher.forceActiveFocus(); });
    }

    readonly property color bgWindow: alloySurface(cSurface)
    readonly property color bgCont:   glass ? ga(cdark(cSecCont), 0.6) : cdark(cSecCont)
    readonly property color bgPop:    glass ? ga(cSurfHigh, 0.97) : cSurfHigh
    readonly property color hovCol:   ga(cOnSurfVar, 0.10)
    readonly property color trackCol: ga(cOnSurfVar, light ? 0.12 : 0.10)
    readonly property color lineCol:  light ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.07)

    function fmtTime(t) { return Lib.fmtTime(t, h24); }
    function dayKey(t) { return Lib.dayKey(t); }
    function dayLabel(t) { return Lib.dayLabel(t, lang, tx); }
    function fullDate(t) { return Lib.fullDate(t, lang, h24); }
    function dirOf(p) { return Lib.dirOf(p); }

    JsonBackend {
        id: backend
        script: Qt.resolvedUrl("scripts/gallery_backend.py")
        routedEvents: ["changed"]
        onEvent: (o) => { rescanDebounce.restart(); if (o.trash) gal.loadTrash(); }
        onFailed: (err) => gal.toast(err, true)
    }
    function call(cmd, args, cb, onEv) { return backend.call(cmd, args, cb, onEv); }

    property var  allItems: []
    property var  trashItems: []
    property bool scanning: false
    property bool scannedOnce: false
    property var  roots: []
    property var  specialDirs: ({})
    property var  extraRoots: []
    property bool hasFfmpeg: true
    property string filter: "all"
    property int  zoom: 1
    property string page: "photos"
    property var  album: null
    property bool prefsLoaded: false

    readonly property var zoomSizes: [px(110), px(150), px(200), px(270)]

    LibraryOps { id: lib; gal: galRef }
    function rescan() { return lib.rescan(); }
    Timer { id: rescanDebounce; interval: 900; onTriggered: gal.rescan() }
    function loadTrash() { return lib.loadTrash(); }

    Component.onCompleted: {
        call("prefs_load", {}, function (ok, p) {
            if (ok && p) {
                if (p.filter) gal.filter = p.filter;
                if (p.zoom !== undefined) gal.zoom = Math.max(0, Math.min(3, p.zoom));
                if (p.extraRoots) gal.extraRoots = p.extraRoots;
            }
            gal.prefsLoaded = true;
        });
        if (visible && !scanning && !scannedOnce) rescan();
    }
    function savePrefs() { return lib.savePrefs(); }
    onFilterChanged: savePrefs()
    onZoomChanged: savePrefs()

    readonly property var currentList: {
        if (page === "albums" && album) return albumItems(album);
        if (page === "albums") return [];
        if (filter === "all") return allItems;
        var f = filter;
        return allItems.filter(function (it) { return it.k === f; });
    }
    function albumItems(al) { return Lib.albumItems(al, allItems, trashItems); }
    readonly property bool inTrash: page === "albums" && album !== null && album.kind === "trash"

    readonly property var albums: Lib.buildAlbums(allItems, trashItems, specialDirs, tx)
    function openAlbum(al) { clearSel(); album = al; gridView.positionViewAtBeginning(); }

    property var thumbs: ({})
    property var _thumbReq: ({})
    property var _thumbAcc: ({})
    property var _thumbPending: []
    function videoThumb(it) { return lib.videoThumb(it); }
    function _requestThumbs() { return lib._requestThumbs(); }
    Timer {
        id: thumbFlush
        interval: 120
        onTriggered: {
            var m = Object.assign({}, gal.thumbs, gal._thumbAcc);
            gal._thumbAcc = ({});
            gal.thumbs = m;
        }
    }

    readonly property int cols: Math.max(2, Math.floor((gridView.width - px(32) + px(3)) / (zoomSizes[zoom] + px(3))))
    readonly property real cell: (gridView.width - px(32) - px(3) * (cols - 1)) / cols
    readonly property var rows: Lib.groupRows(currentList, cols, inTrash, dayLabel)

    property var selMap: ({})
    property int selCount: 0
    readonly property bool selecting: selCount > 0
    function isSel(p) { return selMap[p] === true; }
    function toggleSel(p) { return viewOps.toggleSel(p); }
    function clearSel() { selMap = ({}); selCount = 0; }
    function selectAll() { return viewOps.selectAll(); }
    function selItems() { return viewOps.selItems(); }

    function trashItemsAct(items) { return lib.trashItemsAct(items); }
    function restoreAct(items) { return lib.restoreAct(items); }
    function purgeAct(items) { return lib.purgeAct(items); }
    function removeLocal(items) { return lib.removeLocal(items); }
    function showInFolder(it) { return lib.showInFolder(it); }
    function openExternal(it) { return lib.openExternal(it); }
    function copyImage(it) { return lib.copyImage(it); }

    property var  viewList: []
    property int  viewIndex: -1
    readonly property bool viewing: viewIndex >= 0 && viewIndex < viewList.length
    readonly property var  viewItem: viewing ? viewList[viewIndex] : null
    property bool viewInfo: false
    property bool viewChrome: true
    ViewerOps { id: viewOps; gal: galRef }
    function openViewer(list, i) { return viewOps.openViewer(list, i); }
    function closeViewer() { return viewOps.closeViewer(); }
    function viewStep(d) { return viewOps.viewStep(d); }
    function viewTrashCurrent() { return viewOps.viewTrashCurrent(); }
    property real vZoom: 1
    property real vPanX: 0
    property real vPanY: 0
    function resetZoom() { vZoom = 1; vPanX = 0; vPanY = 0; }
    onViewItemChanged: {
        viewPlayer.stop();
        if (viewItem && viewItem.k === "video") {
            viewPlayer.source = fileUrl(viewItem.p);
            viewPlayer.play();
        } else viewPlayer.source = "";
    }

    MediaPlayer {
        id: viewPlayer
        videoOutput: viewVideo
        audioOutput: AudioOutput { id: viewAudio; volume: 1.0 }
    }

    property var  imgEdit: null
    property string ieTool: "crop"
    property int  ieColor: 0
    property int  ieSize: 1
    property real ieRatio: 0
    property var  ieCrop: ({ x: 0, y: 0, w: 1, h: 1 })
    property var  ieStrokes: []
    property var  ieCur: []
    property bool ieDrawing: false
    property var  ieTexts: []
    property var  ieHistory: []
    property bool ieEditingText: false
    property real ieTextX: 0
    property real ieTextY: 0
    property bool ieBusy: false
    readonly property var inkColors: ["#F44336", "#FF9800", "#FFEB3B", "#4CAF50", "#2196F3", "#9C27B0", "#FFFFFF", "#000000"]
    readonly property var penSizes: [3, 6, 11]
    readonly property var textSizes: [20, 30, 46]

    EditorOps { id: editOps; gal: galRef }
    function openImageEditor(it) { return editOps.openImageEditor(it); }
    function closeImageEditor() { return editOps.closeImageEditor(); }
    function ieUndo() { return editOps.ieUndo(); }
    function ieCommitText() { return editOps.ieCommitText(); }
    function ieSave(replace) { return editOps.ieSave(replace); }

    property var  vidEdit: null
    property real veDur: 0
    property real veW: 0
    property real veH: 0
    property real veStart: 0
    property real veEnd: 0
    property bool veCropOn: false
    property real veRatio: 0
    property var  veCrop: ({ x: 0, y: 0, w: 1, h: 1 })
    property bool veBusy: false
    property real veProgress: 0
    property int  veJob: 0
    function openVideoEditor(it) { return editOps.openVideoEditor(it); }
    function closeVideoEditor() { return editOps.closeVideoEditor(); }
    function veSave(replace) { return editOps.veSave(replace); }
    MediaPlayer {
        id: vePlayer
        videoOutput: veVideo
        audioOutput: AudioOutput { volume: 1.0 }
        onPositionChanged: {
            if (gal.vidEdit && vePlayer.playbackState === MediaPlayer.PlayingState && gal.veEnd > 0 && vePlayer.position / 1000 >= gal.veEnd) {
                vePlayer.pause();
                vePlayer.setPosition(Math.round(gal.veStart * 1000));
            }
        }
        onDurationChanged: {
            if (gal.vidEdit && vePlayer.duration > 0 && gal.veDur <= 0) { gal.veDur = vePlayer.duration / 1000; gal.veEnd = gal.veDur; }
        }
    }

    property string dlgTitle: ""
    property string dlgBody: ""
    property string dlgOk: ""
    property var    dlgFn: null
    property bool   dlgOpen: false
    function confirm(t, b, ok, fn) { dlgTitle = t; dlgBody = b; dlgOk = ok; dlgFn = fn; dlgOpen = true; }

    property bool foldersOpen: false
    property bool filterMenu: false
    property bool saveMenu: false

    GalleryShortcuts { gal: galRef }
    function onEscape() { return viewOps.onEscape(); }
    function editCurrent() { return editOps.editCurrent(); }

    function ratioRect(sw, sh, r) { return Lib.ratioRect(sw, sh, r); }
    readonly property var ratios: [
        { v: 0, label: tx("Libre", "Free") }, { v: 1, label: "1:1" }, { v: 4 / 3, label: "4:3" },
        { v: 16 / 9, label: "16:9" }, { v: 9 / 16, label: "9:16" }
    ]

    Rectangle {
        id: rootBg
        anchors.fill: parent
        color: gal.bgWindow
        border.width: 1
        border.color: gal.ga(gal.cMuted, gal.alloyLine * 0.55)
        Behavior on color { ColorAnimation { duration: gal.themeSwitching ? 0 : 220; easing.type: Easing.OutCubic } }
        clip: true

        Item { id: keyCatcher; focus: true }

        Header { id: header; gal: galRef }

        ContentArea { id: content; gal: galRef }

        NavBar { id: navBar; gal: galRef }

        MouseArea { anchors.fill: parent; visible: gal.filterMenu; z: 40; onClicked: gal.filterMenu = false }
        FilterMenu { id: filterMenuBox; gal: galRef }

        Viewer { id: viewer; gal: galRef }

        ImageEditor { id: imgEditor; gal: galRef }

        VideoEditor { id: vidEditor; gal: galRef }

        MouseArea { anchors.fill: parent; visible: gal.saveMenu; z: 80; onClicked: gal.saveMenu = false }
        SaveMenu { id: saveMenuBox; gal: galRef }

        FoldersDialog { id: foldersDlg; gal: galRef }

        ConfirmDialog { id: confirmDlg; gal: galRef }

        Toast { id: toastBox; gal: galRef }
    }
}
