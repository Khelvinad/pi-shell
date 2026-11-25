import QtQuick
import QtQuick.Window
import QtQuick.Effects
import "../appkit"

Item {
    id: cv
    property var mp: null
    property string src: ""
    property real r: mp.rc(10)
    property string shape: ""
    property real shapeRot: 0
    property string glyph: "music_note"
    property int res: 256
    property string url: ""
    Rectangle {
        anchors.fill: parent
        radius: cv.r
        color: mp.cPrimCont
        visible: cvImg.status !== Image.Ready && cv.shape === ""
        Glyph { anchors.centerIn: parent; text: cv.glyph; size: Math.max(12, cv.width * 0.42); color: mp.m3OnPrimCont }
    }
    ShapeView {
        mp: cv.mp
        anchors.fill: parent
        visible: cvImg.status !== Image.Ready && cv.shape !== ""
        from: cv.shape; to: cv.shape; rot: cv.shapeRot; inset: 1
        fill: mp.cPrimCont
        Glyph { anchors.centerIn: parent; text: cv.glyph; size: Math.max(12, cv.width * 0.42); color: mp.m3OnPrimCont }
    }
    Image {
        id: cvImg
        anchors.fill: parent
        source: cv.url ? cv.url : (cv.src ? mp.fileUrl(cv.src) : "")
        sourceSize: Qt.size(cv.res, cv.res)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: cvImg
        visible: cvImg.status === Image.Ready
        maskEnabled: true
        maskSource: cvMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
    Item {
        id: cvMask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true
        Rectangle { visible: cv.shape === ""; anchors.fill: parent; radius: cv.r; color: "black"; antialiasing: true }
        ShapeView { mp: cv.mp; visible: cv.shape !== ""; anchors.fill: parent; from: cv.shape; to: cv.shape; rot: cv.shapeRot; inset: 1; fill: "black" }
    }
}
