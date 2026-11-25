import QtQuick
import QtQuick.Window
import QtQuick.Effects
import "FieldIndex.js" as FieldIndex

// One parallax depth: shapes indexed into cells, shown as culled cells or a baked texture, optional DoF blur
Item {
    id: field
    property var layerData: null
    property var host: null
    property bool allowBake: true
    property real camX: 0
    property real camY: 0
    property real originX: 0
    property real originY: 0
    property real boundX: 0
    property real boundY: 0
    readonly property real depth: layerData ? layerData.depth : 1
    readonly property real cell: layerData ? layerData.cell : 512
    readonly property real dpr: Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
    readonly property real ox: Math.round((originX + camX * depth) * dpr) / dpr
    readonly property real oy: Math.round((originY + camY * depth) * dpr) / dpr
    readonly property string mode: !layerData ? "" : !(allowBake && layerData.bake) ? "cells" : layerData.wrapX ? "tile" : "bake"
    property var index: null
    property var geo: ({})
    property int geoVersion: 0
    property bool geoDone: false
    property int job: 0
    property int liveCells: 0
    property int shownCells: 0
    property int liveSlots: 0
    property bool ready: false

    function rebuild() {
        if (!ready || !layerData || !host) return;
        index = null;
        index = FieldIndex.build(layerData.passes, cell);
        geo = {}; geoDone = false; geoVersion++;
        job = host.request(field, index.keys, index.buckets, cell);
    }
    function addGeo(chunk, done) {
        for (var k in chunk) geo[k] = chunk[k];
        geoDone = done;
        geoVersion++;
        if (done) host.finished(field);
    }

    onLayerDataChanged: rebuild()
    onHostChanged: rebuild()
    Component.onCompleted: { ready = true; rebuild(); }
    Component.onDestruction: { ready = false; if (host) host.forget(field); }

    readonly property real blurPx: allowBake && layerData && layerData.blur ? layerData.blur : 0
    Item {
        anchors.fill: parent
        layer.enabled: field.blurPx > 0
        layer.textureSize: Qt.size(Math.ceil(width / 2), Math.ceil(height / 2))
        layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: Math.round(field.blurPx / 2); autoPaddingEnabled: false }
        Loader {
            anchors.fill: parent
            active: field.index !== null
            sourceComponent: field.mode === "cells" ? cellsView : field.mode === "bake" ? bakedView : tiledView
        }
    }
    Component { id: cellsView; CellView { fld: field } }
    Component { id: bakedView; BakedView { fld: field } }
    Component { id: tiledView; TiledView { fld: field } }
}
