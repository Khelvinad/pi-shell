pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import QtQuick.Controls
import "../appkit"

Item {
    id: doc
    property alias banner: banner
    property alias blink: blink
    property alias gutter: gutter
    property alias idxTimer: idxTimer
    property alias te: flick.te
    readonly property var ed: Window.window
    anchors.fill: parent
    visible: ed.cur === doc

    property string path: ""
    property string untitledName: ""
    readonly property bool untitled: path === ""
    readonly property string title: untitled ? untitledName : ed.baseName(path)
    property bool   dirty: false
    property bool   metaDirty: false
    property bool   loading: false
    property bool   saving: false
    property string savedText: ""
    property string encoding: "utf-8"
    property bool   bom: false
    property string eol: "\n"
    property real   mtime: 0
    property bool   writable: true
    property bool   useTabs: false
    property bool   changedOnDisk: false
    property bool   missing: false
    property bool   isNew: false

    property var  starts: [0]
    property int  lineTotal: 1
    property int  curLine: 0
    property int  curCol: 0
    property int  selLo: 0
    property int  selHi: 0
    property int  selChars: 0
    property var  gutterRows: []
    property var  hlRows: []
    property var  matches: []
    property int  matchIdx: -1

    readonly property alias area: flick.te
    readonly property alias flick: flick

    onDirtyChanged: ed.noteDirty()
    onVisibleChanged: if (visible) Qt.callLater(doc.updateGutter)

    DocView { id: docView; ed: doc.ed; doc: doc }
    function setContent(d, opts) { return docView.setContent(d, opts); }
    function replaceAllText(t) { return docView.replaceAllText(t); }
    function recheck() { return docView.recheck(); }
    function reindex() { return docView.reindex(); }
    function sync() { if (idxTimer.running) { idxTimer.stop(); reindex(); } }
    Timer { id: idxTimer; interval: 60; onTriggered: { doc.reindex(); if (ed.showSearch && ed.cur === doc) ed.searchSoon(false); } }
    function onEdited() { return docView.onEdited(); }

    function lineOf(pos) { return docView.lineOf(pos); }
    function lineEnd(i) { return i + 1 < starts.length ? starts[i + 1] - 1 : te.length; }
    function cursorMoved() { return docView.cursorMoved(); }
    function selLines() { return docView.selLines(); }
    function selectLines(a, b) { return docEdit.selectLines(a, b); }
    function selectLineCmd() { return docEdit.selectLineCmd(); }
    function setSel(s, e, cursorAtStart) { return docEdit.setSel(s, e, cursorAtStart); }
    property var cmpUndo: []
    property var cmpRedo: []
    DocEdit { id: docEdit; ed: doc.ed; doc: doc }
    function replaceRange(a, b, str) { return docEdit.replaceRange(a, b, str); }
    function undo() { return docEdit.undo(); }
    function redo() { return docEdit.redo(); }
    function deleteLines() { return docEdit.deleteLines(); }
    function duplicateLines() { return docEdit.duplicateLines(); }
    function moveLines(dir) { return docEdit.moveLines(dir); }
    function indentUnit() { return docEdit.indentUnit(); }
    function indentLines(dir) { return docEdit.indentLines(dir); }
    function gotoLine(l, c) { return docEdit.gotoLine(l, c); }

    function handleKey(e) { return docEdit.handleKey(e); }

    function ensureVisible(r) { return docView.ensureVisible(r); }
    function centerOn(s, e) { return docView.centerOn(s, e); }
    function updateGutter() { return docView.updateGutter(); }

    property bool cursorOn: true
    Timer { id: blink; interval: 530; repeat: true; running: te.activeFocus && ed.visible; onTriggered: doc.cursorOn = !doc.cursorOn }

    DocBanner { id: banner; ed: doc.ed; doc: doc }

    DocGutter { id: gutter; ed: doc.ed; doc: doc }

    DocFlick { id: flick; ed: doc.ed; doc: doc }

    DocWheel { id: wheelArea; ed: doc.ed; doc: doc }

    Text {
        anchors.centerIn: parent
        visible: doc.loading
        text: ed.tx("Cargando…", "Loading…")
        font.family: ed.fontB
        font.pixelSize: ed.px(13)
        color: ed.cMuted
    }
}
