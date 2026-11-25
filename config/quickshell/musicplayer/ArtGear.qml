import QtQuick
import QtQuick.Window
import QtQuick.Effects
import "../appkit"
import "../widgets/GearRing.js" as GearRing

Item {
    id: ag
    property var mp: null
    property string artPath: ""
    property real pct: 0
    property bool running: false
    property real rotOffset: 0
    NumberAnimation {
        id: agRot
        target: ag; property: "rotOffset"
        from: 0; to: Math.PI * 2; duration: 20000
        loops: Animation.Infinite
    }
    Component.onCompleted: if (running) agRot.start()
    onRunningChanged: {
        if (running) { if (agRot.paused) agRot.resume(); else if (!agRot.running) agRot.start(); }
        else if (agRot.running) agRot.pause();
    }
    Rectangle {
        anchors.fill: parent
        color: mp.cPrimCont
        visible: agImg.status !== Image.Ready
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: agMask; maskThresholdMin: 0.5; maskSpreadAtMin: 0.05 }
    }
    Glyph {
        anchors.centerIn: parent
        visible: agImg.status !== Image.Ready
        text: "music_note"
        size: Math.round(ag.width * 0.32)
        color: mp.cPrimary
    }
    Image {
        id: agImg
        anchors.fill: parent
        sourceSize: Qt.size(640, 640)
        fillMode: Image.PreserveAspectCrop
        source: ag.artPath ? mp.fileUrl(ag.artPath) : ""
        asynchronous: true
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: agMask; maskThresholdMin: 0.5; maskSpreadAtMin: 0.05 }
    }
    Item {
        id: agMask
        anchors.fill: parent
        clip: true
        visible: false
        layer.enabled: true
        Canvas {
            width: ag.width * 1.5
            height: ag.height * 1.5
            anchors.centerIn: parent
            rotation: -ag.rotOffset * 180 / Math.PI
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                GearRing.maskGear(ctx, width / 2, height / 2, ag.width * 0.38);
            }
            Component.onCompleted: requestPaint()
        }
    }
    Canvas {
        id: agRing
        anchors.fill: parent
        property real pct: ag.pct
        Behavior on pct { NumberAnimation { duration: 400; easing.type: Easing.Linear } }
        property real rotOffset: ag.rotOffset
        property color ringColor: mp.cPrimary
        property color trackColor: mp.ga(Qt.darker(mp.cPrimary, 2.2), mp.glass ? 0.5 : 1)
        onTrackColorChanged: requestPaint()
        onPctChanged: requestPaint()
        onRotOffsetChanged: requestPaint()
        onRingColorChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            var k = Math.min(width, height) / 248;
            GearRing.progressRing(ctx, width / 2, height / 2, Math.min(width, height) * 0.42, pct, rotOffset, 14 * k,
                Math.max(3, 7 * k), trackColor, ringColor);
        }
        Component.onCompleted: requestPaint()
    }
}
