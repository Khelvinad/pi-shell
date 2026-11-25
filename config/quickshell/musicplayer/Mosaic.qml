import QtQuick
import QtQuick.Window
import QtQuick.Effects

Item {
    id: mo
    property var mp: null
    property var arts: []
    property real r: mp.rc(12)
    property string shape: ""
    property real shapeRot: 0
    property string glyph: "queue_music"
    readonly property int n: arts ? arts.length : 0
    Cover {
        mp: mo.mp
        anchors.fill: parent
        visible: mo.n < 4
        r: mo.r
        shape: mo.shape
        shapeRot: mo.shapeRot
        src: mo.n ? mo.arts[0] : ""
        glyph: mo.glyph
        res: mo.width > 120 ? 512 : 256
    }
    Item {
        anchors.fill: parent
        visible: mo.n >= 4
        layer.enabled: visible
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: moMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
        Grid {
            anchors.fill: parent
            columns: 2
            Repeater {
                model: mo.n >= 4 ? mo.arts.slice(0, 4) : []
                delegate: Image {
                    required property var modelData
                    width: mo.width / 2; height: mo.height / 2
                    source: mp.fileUrl(modelData)
                    sourceSize: Qt.size(256, 256)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
        }
    }
    Item {
        id: moMask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle { visible: mo.shape === ""; anchors.fill: parent; radius: mo.r; color: "black"; antialiasing: true }
        ShapeView { mp: mo.mp; visible: mo.shape !== ""; anchors.fill: parent; from: mo.shape; to: mo.shape; rot: mo.shapeRot; inset: 1; fill: "black" }
    }
}
