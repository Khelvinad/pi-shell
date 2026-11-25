import QtQuick
import QtQuick.Controls
import QtMultimedia
import Quickshell
import Quickshell.Io
import "../appkit"
import "../lyricsync"
import "../lyricsync/LsCore.js" as Core
import "../ui" as RcUi

Item {
    id: ls
    readonly property var lsRef: ls
    property alias player: player
    property alias toolErr: toolErr
    property alias toolGuard: toolGuard
    property alias toolProc: toolProc
    property alias audMa: tl.audMa
    property alias foot: foot
    property alias head: head
    property alias hint: hint
    property alias lineText: lower.lineText
    property alias lti: lower.lti
    property alias lyrMa: tl.lyrMa
    property alias toolbar: toolbar
    property var mp
    property bool open: false

    visible: opacity > 0.01
    opacity: open ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    enabled: open

    function px(n) { return mp ? mp.px(n) : n; }
    function rc(r) { return mp ? mp.rc(r) : r; }
    function tx(es, en) { return mp ? mp.tx(es, en) : es; }
    function ga(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function css(c, a) {
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + (a === undefined ? c.a : a) + ")";
    }
    readonly property color cPri:   mp ? mp.cPrimary : "#D0BCFF"
    readonly property color cOnPri: mp ? mp.cOnPrimary : "#381E72"
    readonly property color cTer:   mp ? mp.cTertiary : "#EFB8C8"
    readonly property color cSurf:  mp ? mp.cSurface : "#1C1B1F"
    readonly property color cText:  mp ? mp.cOnSurface : "#E6E1E5"
    readonly property color cVar:   mp ? mp.cOnSurfVar : "#CAC4D0"
    readonly property color cMuted: mp ? mp.cMuted : "#8E8A93"
    readonly property color cErr:   mp ? mp.cError : "#F2B8B5"
    readonly property color cLine:  mp ? mp.lineCol : Qt.rgba(1, 1, 1, 0.07)
    readonly property color cField: mp ? mp.bgField : Qt.rgba(1, 1, 1, 0.07)
    readonly property color cPop:   mp ? mp.bgPop : "#332E45"
    readonly property bool  light:  mp ? mp.light : false
    readonly property string fA: mp ? mp.fontA : "sans-serif"
    readonly property string fB: mp ? mp.fontB : "sans-serif"

    property string path: ""
    property var    info: null
    property real   dur: 0
    property var    peaks: []
    property real   peakRate: 100
    property bool   loading: false
    property bool   waveLoading: false
    property string waveErr: ""
    property var    segs: []
    property var    blocks: []
    property var    meta: []
    property bool   hasTag: false
    property bool   hasLrc: false
    property string src: "tag"
    property string target: "tag"
    property string note: ""
    property real   origFirst: -1
    property int    nextId: 1

    property var    sel: ({})
    property int    selRev: 0
    property int    focB: -1
    property int    focI: -1
    property int    focRev: 0
    property int    selSeg: -1

    property string tool: "select"
    property bool   magnet: true
    property bool   stretchMode: false
    property bool   follow: true
    property bool   backup: true
    property real   rate: 1
    property real   pps: 50
    property real   scrollX: 0
    property real   viewW: 600
    property real   playT: 0
    property real   snapGuide: -1
    property bool   saving: false
    property bool   shiftHeld: false

    property var    hist: []
    property var    fut: []
    property int    ver: 0
    property int    verSeq: 0
    property int    savedVer: 0
    readonly property bool dirty: ver !== savedVer
    readonly property bool audioCut: { for (var i = 0; i < segs.length; i++) if (!segs[i].on) return true; return false; }
    readonly property real keptDur: { var d = 0; for (var i = 0; i < segs.length; i++) if (segs[i].on) d += segs[i].e - segs[i].s; return d; }
    readonly property int  lineCount: { var n = 0; for (var i = 0; i < blocks.length; i++) n += blocks[i].lines.length; return n; }
    readonly property int  cutLines: {
        var _ = segs, n = 0;
        for (var i = 0; i < blocks.length; i++) for (var k = 0; k < blocks[i].lines.length; k++) if (!segOnAt(blocks[i].lines[k].t)) n++;
        return n;
    }
    readonly property real firstT: blocks.length ? blocks[0].lines[0].t : -1
    readonly property real shownOffset: origFirst >= 0 && firstT >= 0 ? firstT - origFirst : 0

    property bool   wasMainPlaying: false
    property string confirmKind: ""
    property var    confirmFn: null

    readonly property string toolPath: {
        var u = Qt.resolvedUrl("../scripts/lyric_sync_tool.py").toString();
        return u.indexOf("file://") === 0 ? decodeURIComponent(u.substring(7)) : u;
    }

    function clamp(v, a, b) { return Core.clamp(v, a, b); }
    function clone(o) { return Core.clone(o); }
    function t2x(t) { return t * pps - scrollX; }
    function x2t(x) { return (x + scrollX) / pps; }
    function bStart(b) { return Core.bStart(b); }
    function bLast(b) { return Core.bLast(b); }
    function lineEnd(b, k) { return Core.lineEnd(b, k); }
    function idxOf(id) { for (var i = 0; i < blocks.length; i++) if (blocks[i].id === id) return i; return -1; }
    function fmtT(t, cs) { return Core.fmtT(t, cs); }
    function fmtOff(d) { return Core.fmtOff(d); }
    function stamp(t) { return Core.stamp(t); }
    function median(a) { return Core.median(a); }
    function segOnAt(t) { return Core.segOnAt(segs, t); }
    function segIndexAt(t) { return Core.segIndexAt(segs, t); }
    function mapT(t) { return Core.mapT(segs, t); }
    function flatLines() {
        var out = [];
        for (var i = 0; i < blocks.length; i++)
            for (var k = 0; k < blocks[i].lines.length; k++)
                out.push({ b: blocks[i].id, bi: i, k: k, t: blocks[i].lines[k].t, s: blocks[i].lines[k].s, e: lineEnd(blocks[i], k) });
        return out;
    }
    readonly property var flat: flatLines()

    LsIo { id: io; ls: lsRef }
    function openFor(p, initialText) { return io.openFor(p, initialText); }
    function loadWave() { return io.loadWave(); }
    function requestClose() { return io.requestClose(); }
    function close(force) { return io.close(force); }
    function askConfirm(kind, fn) { confirmKind = kind; confirmFn = fn; }

    function loadText(text, markDirty) { return io.loadText(text, markDirty); }
    function parseEdit(text) { return Core.parseEdit(text); }
    function buildBlocks(items, multi) { return editOps.buildBlocks(items, multi); }
    function splitBig(list) { return editOps.splitBig(list); }
    function buildPlain(rows) { return editOps.buildPlain(rows); }
    function buildLrc(mapped) { return Core.buildLrc(blocks, meta, segs, mapped); }

    LsHistory { id: hist; ls: lsRef }
    function stateStr() { return hist.stateStr(); }
    function pushUndo(st) { return hist.pushUndo(st); }
    function setState(st) { return hist.setState(st); }
    function undo() { return hist.undo(); }
    function redo() { return hist.redo(); }
    function edit(fn) { return hist.edit(fn); }
    function normBlocks(nb) { return Core.normBlocks(nb); }
    function normSegs(ns) { return Core.normSegs(dur, ns); }
    function fixSel() { return hist.fixSel(); }

    function isSel(id) { var _ = selRev; return !!sel[id]; }
    function selectOnly(id) { return hist.selectOnly(id); }
    function toggleSel(id) { return hist.toggleSel(id); }
    function selectAll() { return hist.selectAll(); }
    function clearSel() { return hist.clearSel(); }
    function selSet() { return hist.selSet(); }
    function allSet() { return hist.allSet(); }
    function selCount() { var _ = selRev, n = 0; for (var k in sel) n++; return n; }
    function setFocus(id, k) { return hist.setFocus(id, k); }
    function focusLine() { return hist.focusLine(); }
    function stepFocus(d) { return hist.stepFocus(d); }
    LsView { id: view; ls: lsRef }
    function reveal(t) { return view.reveal(t); }

    function snapPoints(excl) { return view.snapPoints(excl); }
    // returns the offset to add so that one of `cands` lands on a point
    function snapDelta(cands, pts) { return view.snapDelta(cands, pts); }
    function snapTime(t, excl) { return view.snapTime(t, excl); }

    function moveClamp(nb, set, dt) { return Core.moveClamp(dur, nb, set, dt); }
    function applyMove(nb, set, dt) { return Core.applyMove(nb, set, dt); }
    LsEdit { id: editOps; ls: lsRef }
    function nudge(dt, all) { return editOps.nudge(dt, all); }
    function setLineTime(id, k, t, ripple) { return editOps.setLineTime(id, k, t, ripple); }
    function markHere(ripple) { return editOps.markHere(ripple); }
    function splitBlock(id, k) { return editOps.splitBlock(id, k); }
    function splitAtTime(t) { return editOps.splitAtTime(t); }
    function joinBlocks() { return editOps.joinBlocks(); }
    function addLineAt(t) { return editOps.addLineAt(t); }
    function deleteSel() { return editOps.deleteSel(); }
    function deleteFocusLine() { return editOps.deleteFocusLine(); }
    function splitLineText(pos) { return editOps.splitLineText(pos); }
    property string _textUndoKey: ""
    function setLineText(text) { return editOps.setLineText(text); }
    function replaceLyrics(text, label) { return editOps.replaceLyrics(text, label); }

    function cutAudioAt(t) { return editOps.cutAudioAt(t); }
    function toggleSeg(i) { return editOps.toggleSeg(i); }
    function restoreAudio() { return editOps.restoreAudio(); }

    readonly property real minPps: calcMinPps()
    function calcMinPps() { return view.calcMinPps(); }
    readonly property real maxPps: 900
    function clampScroll(v) { return view.clampScroll(v); }
    property bool autoFit: true
    function fit() { return view.fit(); }
    function initialView() { return view.initialView(); }
    function zoomAt(f, x) { return view.zoomAt(f, x); }
    onViewWChanged: { var m = calcMinPps(); if (autoFit || pps < m) pps = m; scrollX = clampScroll(scrollX); }
    onDurChanged: if (autoFit) pps = calcMinPps()

    readonly property bool playing: player.playbackState === MediaPlayer.PlayingState
    property real _basePos: 0
    property real _baseStamp: 0
    property bool scrubbing: false
    MediaPlayer {
        id: player
        playbackRate: ls.rate
        audioOutput: AudioOutput { volume: ls.mp ? (ls.mp.muted ? 0 : ls.mp.volume * ls.mp.volume) : 0.8 }
        onPositionChanged: {
            ls._basePos = player.position / 1000;
            ls._baseStamp = Date.now();
            if (!ls.playing && !ls.scrubbing) ls.playT = ls._basePos;
        }
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.EndOfMedia) ls.playT = ls.dur
        onPlaybackStateChanged: { ls._basePos = player.position / 1000; ls._baseStamp = Date.now(); }
    }
    Timer {
        interval: 16; repeat: true
        running: ls.open && ls.playing
        onTriggered: ls.tick()
    }
    function tick() { return view.tick(); }
    function seek(t) { return view.seek(t); }
    function togglePlay() { return view.togglePlay(); }
    function cycleRate() { return view.cycleRate(); }

    property var _toolQ: []
    Process {
        id: toolProc
        property var cb: null
        property bool done: true
        stdout: StdioCollector { id: toolOut; onStreamFinished: ls._toolDone(this.text) }
        stderr: StdioCollector { id: toolErr }
        onExited: (code, status) => toolGuard.restart()
    }
    Timer { id: toolGuard; interval: 500; onTriggered: if (!toolProc.done) ls._toolDone("") }
    function runTool(args, cb) { return io.runTool(args, cb); }
    function _toolNext() { return io._toolNext(); }
    function _toolDone(text) { return io._toolDone(text); }

    function save() { return io.save(); }
    function importFile() { return io.importFile(); }
    function importPath(f) { return io.importPath(f); }
    property bool fetching: false
    function fetchOnline() { return io.fetchOnline(); }
    function switchSource(s) { return io.switchSource(s); }

    property var dragSt: null
    LsPointer { id: pointer; ls: lsRef }
    function hitLyr(x) { return pointer.hitLyr(x); }
    function lyrCursor(h, pressedNow) { return pointer.lyrCursor(h, pressedNow); }
    function lyrPress(m, item) { return pointer.lyrPress(m, item); }
    function lyrMove(m) { return pointer.lyrMove(m); }
    function lyrRelease() { return pointer.lyrRelease(); }
    property real _lastEdge: 0
    function edgeScroll(x) { return view.edgeScroll(x); }
    function lyrMenu(h, t, gx, gy) { return pointer.lyrMenu(h, t, gx, gy); }

    function hitAud(x) { return pointer.hitAud(x); }
    function audPress(m, item) { return pointer.audPress(m, item); }
    function clearSelKeepSeg() { return hist.clearSelKeepSeg(); }
    function audMove(m) { return pointer.audMove(m); }
    function audRelease() { return pointer.audRelease(); }
    function audMenu(i, t, gx, gy) { return pointer.audMenu(i, t, gx, gy); }

    Keys.onPressed: (e) => {
        if (!ls.open) return;
        var ctrl = e.modifiers & Qt.ControlModifier, sh = e.modifiers & Qt.ShiftModifier, alt = e.modifiers & Qt.AltModifier;
        ls.shiftHeld = !!sh;
        var k = e.key, done = true;
        if (ls.confirmKind !== "") { if (k === Qt.Key_Return || k === Qt.Key_Enter) ls.confirmYes(); else if (k === Qt.Key_Escape) ls.confirmKind = ""; e.accepted = true; return; }
        if (ctrl && k === Qt.Key_Z && !sh) ls.undo();
        else if (ctrl && (k === Qt.Key_Y || (k === Qt.Key_Z && sh))) ls.redo();
        else if (ctrl && k === Qt.Key_S) ls.save();
        else if (ctrl && k === Qt.Key_A) ls.selectAll();
        else if (k === Qt.Key_Space) ls.togglePlay();
        else if ((k === Qt.Key_Left || k === Qt.Key_Right) && alt) ls.nudge((k === Qt.Key_Left ? -1 : 1) * (sh ? 0.5 : 0.05), false);
        else if (k === Qt.Key_Left || k === Qt.Key_Right) { ls.seek(ls.playT + (k === Qt.Key_Left ? -1 : 1) * (sh ? 5 : 1)); ls.reveal(ls.playT); }
        else if (k === Qt.Key_Up) ls.stepFocus(-1);
        else if (k === Qt.Key_Down) ls.stepFocus(1);
        else if (k === Qt.Key_Home) { ls.seek(0); ls.reveal(0); }
        else if (k === Qt.Key_End) { ls.seek(ls.dur); ls.reveal(ls.dur); }
        else if (k === Qt.Key_V && !ctrl) ls.tool = "select";
        else if (k === Qt.Key_C && !ctrl) ls.tool = ls.tool === "razor" ? "select" : "razor";
        else if (k === Qt.Key_S && !ctrl) ls.splitAtTime(ls.playT);
        else if (k === Qt.Key_X && !ctrl) ls.cutAudioAt(ls.playT);
        else if (k === Qt.Key_J && !ctrl) ls.joinBlocks();
        else if (k === Qt.Key_N && !ctrl) ls.addLineAt(ls.playT);
        else if (k === Qt.Key_T && !ctrl) ls.markHere(!sh);
        else if (k === Qt.Key_M && !ctrl) ls.magnet = !ls.magnet;
        else if (k === Qt.Key_Delete || k === Qt.Key_Backspace) { if (sh) ls.deleteFocusLine(); else ls.deleteSel(); }
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) { if (ls.focusLine()) { lineText.input.forceActiveFocus(); lineText.input.selectAll(); } }
        else if (k === Qt.Key_Plus || k === Qt.Key_Equal) ls.zoomAt(1.4, ls.t2x(ls.playT));
        else if (k === Qt.Key_Minus) ls.zoomAt(1 / 1.4, ls.t2x(ls.playT));
        else if (k === Qt.Key_0) ls.fit();
        else if (k === Qt.Key_Escape) ls.escapeKey();
        else done = false;
        e.accepted = done;
    }
    Keys.onReleased: (e) => { ls.shiftHeld = !!(e.modifiers & Qt.ShiftModifier); }
    onHistChanged: if (hist.length) note = ""
    function escapeKey() { return io.escapeKey(); }
    function confirmYes() { return io.confirmYes(); }

    Rectangle {
        anchors.fill: parent
        color: ls.mp && ls.mp.glass ? ls.ga(ls.cSurf, 0.94) : ls.cSurf
    }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => {}; onPressed: ls.forceActiveFocus() }

    DropArea {
        anchors.fill: parent
        onEntered: (d) => { if (!d.hasUrls) d.accepted = false; }
        onDropped: (d) => {
            for (var i = 0; i < d.urls.length; i++) {
                var f = ls.mp.urlToPath(d.urls[i]);
                if (/\.(lrc|txt)$/i.test(f)) { ls.importPath(f); return; }
            }
            ls.mp.toast(ls.tx("Suelta un archivo .lrc o .txt", "Drop a .lrc or .txt file"), true);
        }
    }

    readonly property real headH: px(64)
    readonly property real toolH: px(48)
    readonly property real rulerH: px(26)
    readonly property real ovH: px(30)
    readonly property real footH: px(62)
    readonly property real hdrW: px(178)
    readonly property real trackH: clamp((height - headH - toolH - rulerH - ovH - footH - px(60) - px(150)) / 2, px(74), px(150))

    Header { id: head; ls: lsRef }

    Toolbar { id: toolbar; ls: lsRef }

    Timeline { id: tl; ls: lsRef }
    function wheel(w, x) { return view.wheel(w, x); }

    Text {
        id: hint
        anchors.top: tl.bottom; anchors.topMargin: px(6)
        x: px(24); width: parent.width - px(48)
        elide: Text.ElideRight; RcUi.Marquee {}
        text: ls.note !== "" ? "ⓘ  " + ls.note
            : ls.tool === "razor" ? ls.tx("Tijera: clic en un bloque de letra lo divide en la línea más cercana · clic en el audio lo corta · Esc vuelve a seleccionar",
                                          "Razor: click a lyric block to split it at the nearest line · click the audio to cut it · Esc to go back")
            : ls.tx("Arrastra un bloque para moverlo · sus bordes lo recortan (Alt estira) · los separadores ajustan cada línea · Ctrl+arrastrar o «Mover todo» mueve toda la letra · T marca la línea en el cursor",
                    "Drag a block to move it · its edges trim it (Alt stretches) · separators adjust each line · Ctrl+drag or “Move all” moves all lyrics · T stamps the line at the playhead")
        font.family: ls.fB; font.pixelSize: px(11)
        color: ls.note !== "" ? ls.cTer : ls.cMuted
    }

    LowerPane { id: lower; ls: lsRef }

    Footer { id: foot; ls: lsRef }

    ConfirmOverlay { id: confirmLayer; ls: lsRef }

}
