import QtQuick
import QtQuick.Window
import "SceneCatalog.js" as Catalog

// Renders a scene at its resting camera to a PNG: qml SceneSnapshot.qml -- <id> <width> <height> <out.png>
Window {
    id: win
    readonly property var args: Qt.application.arguments.slice(Qt.application.arguments.indexOf("--") + 1)
    readonly property var entry: Catalog.get(args[0])
    width: parseInt(args[1]) || 1920
    height: parseInt(args[2]) || 1080
    visible: true
    ShapeScene {
        id: scene
        anchors.fill: parent
        generator: win.entry ? win.entry.gen : null
        seed: win.entry ? win.entry.seed : 1
        allowBake: false
    }
    Timer {
        interval: 400; running: true; repeat: true
        property int ticks: 0
        onTriggered: {
            if (scene.busy > 0 && ++ticks < 100) return;
            running = false;
            if (!win.entry) { console.error("unknown scene", win.args[0]); Qt.exit(1); return; }
            scene.grabToImage(function(r) { Qt.exit(r.saveToFile(win.args[3]) ? 0 : 1); });
        }
    }
}
