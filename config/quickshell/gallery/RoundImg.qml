import QtQuick
import QtQuick.Window
import QtQuick.Effects

Item {
    id: ri
    readonly property var gal: Window.window
    property string source: ""
    property real radius: gal.rc(14)
    property size sourceSize: Qt.size(320, 320)
    Image {
        id: riImg
        anchors.fill: parent
        source: ri.source
        sourceSize: ri.sourceSize
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        autoTransform: true
        smooth: true
        visible: false
    }
    Rectangle { id: riMask; anchors.fill: parent; radius: ri.radius; visible: false; layer.enabled: true }
    MultiEffect {
        anchors.fill: parent
        source: riImg
        maskEnabled: true
        maskSource: riMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
}
