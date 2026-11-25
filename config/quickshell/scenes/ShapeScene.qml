import QtQuick
import "../theme"
import "SceneGeo.js" as Geo

// Hosts a generated scene (SceneCatalog): background, one ShapeField per depth, outline worker, MSAA layer
Rectangle {
    id: scene
    property var generator: null
    property int seed: 1
    property real camX: 0
    property real camY: 0
    property bool allowBake: true
    readonly property var sceneData: generator && width > 0 && height > 0 ? generator.build(width, height, seed) : null
    property int busy: 0
    property int pendingSlots: 0
    property int pendingBakes: 0
    property int jobSeq: 0
    property var jobs: ({})
    property var outbox: []
    readonly property int liveCells: countCells("liveCells")
    readonly property int shownCells: countCells("shownCells")
    readonly property int liveSlots: countCells("liveSlots")
    function countCells(prop) {
        var n = 0;
        for (var i = 0; i < fields.count; i++) { var f = fields.itemAt(i); if (f) n += f[prop]; }
        return n;
    }
    function send(m) { if (worker.ready) worker.sendMessage(m); else outbox.push(m); }
    function request(field, keys, buckets, cell) {
        forget(field);
        var id = ++jobSeq;
        jobs[id] = field;
        busy++;
        send({ job: id, keys: keys, buckets: buckets, cell: cell });
        return id;
    }
    function finished(field) { if (jobs[field.job]) { delete jobs[field.job]; busy--; } }
    function forget(field) { finished(field); }

    color: sceneData ? sceneData.bg : "black"
    property int samples: 4
    layer.enabled: samples > 1
    layer.samples: samples
    M3Shapes { id: shapeLib; count: 160 }
    WorkerScript {
        id: worker
        source: "SceneWorker.mjs"
        onReadyChanged: if (ready) {
            sendMessage({ units: Geo.units(shapeLib) });
            for (var i = 0; i < scene.outbox.length; i++) sendMessage(scene.outbox[i]);
            scene.outbox = [];
        }
        onMessage: (m) => { var f = scene.jobs[m.job]; if (f) f.addGeo(m.geo, m.done); }
    }
    Repeater {
        id: fields
        model: scene.sceneData ? scene.sceneData.layers : []
        ShapeField {
            required property var modelData
            anchors.fill: parent
            host: scene
            allowBake: scene.allowBake
            layerData: modelData
            camX: scene.camX
            camY: scene.camY
            originX: scene.width / 2
            originY: scene.height / 2
            boundX: scene.sceneData.maxX || 0
            boundY: scene.sceneData.maxY || 0
        }
    }
}
