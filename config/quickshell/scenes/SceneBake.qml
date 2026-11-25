import QtQuick
import QtQuick.Window

// Renders a field's cells once into a texture when their outlines are ready, then frees them
Item {
    id: bake
    property var fld: null
    property real boxX: 0
    property real boxY: 0
    property real boxW: 1
    property real boxH: 1
    property real quality: 1
    property bool showTexture: true
    property var cells: []
    property int frames: 0
    property bool waiting: false
    property int waited: 0
    property bool counted: false
    function count(on) { if (on === counted || !fld || !fld.host) return; counted = on; fld.host.pendingBakes += on ? 1 : -1; }
    readonly property alias texture: tex
    readonly property var qwin: Window.window

    function build() {
        if (cells.length || !fld || !fld.geoDone) return;
        var keys = fld.index.keys, made = [];
        for (var k = 0; k < keys.length; k++) {
            var ij = keys[k].split(",");
            made.push(slots.place(+ij[0], +ij[1], fld.cell, fld.geo[keys[k]], true));
        }
        cells = made;
        count(true);
        waiting = true;
        frames = 1;
        if (qwin) qwin.update();
    }
    function shown() {
        for (var p = bake; p; p = p.parent) if (!p.visible || p.opacity <= 0) return false;
        return true;
    }
    function releaseCells() {
        for (var i = 0; i < cells.length; i++) slots.free(cells[i]);
        cells = [];
        slots.drain();
    }

    Item {
        id: box
        width: bake.boxW; height: bake.boxH
        SceneSlots { id: slots; x: -bake.boxX; y: -bake.boxY; passes: bake.fld.layerData.passes.length; poolCap: 0; curve: bake.fld.layerData.curve !== false }
    }
    ShaderEffectSource {
        id: tex
        width: bake.boxW; height: bake.boxH
        sourceItem: box
        hideSource: true
        live: false
        visible: bake.showTexture
        smooth: bake.quality < 1
        textureSize: Qt.size(Math.ceil(bake.boxW * bake.quality * bake.fld.dpr), Math.ceil(bake.boxH * bake.quality * bake.fld.dpr))
    }
    Connections { target: bake.fld; function onGeoDoneChanged() { bake.build(); } }
    Connections {
        target: bake.qwin
        enabled: bake.frames > 0
        function onFrameSwapped() {
            if (bake.waiting) {
                if (!bake.shown()) { bake.frames = 0; retry.start(); return; }
                var left = 0;
                for (var i = 0; i < bake.cells.length; i++) if (slots.processing(bake.cells[i])) left++;
                if (left && ++bake.waited < 120) { bake.qwin.update(); return; }
                bake.waiting = false;
                tex.live = true;
                tex.scheduleUpdate();
                bake.frames = 3;
            } else if (--bake.frames <= 0) {
                tex.live = false;
                bake.releaseCells();
                bake.count(false);
                return;
            }
            bake.qwin.update();
        }
    }
    Timer {
        id: retry
        interval: 100; repeat: true
        onTriggered: if (bake.shown()) { stop(); bake.frames = 1; if (bake.qwin) bake.qwin.update(); }
    }
    Component.onCompleted: build()
    Component.onDestruction: count(false)
}
