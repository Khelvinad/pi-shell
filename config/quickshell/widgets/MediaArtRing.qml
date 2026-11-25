import QtQuick
import QtQuick.Effects
import "../ui"
import "../ui/CrispScale.js" as Crisp
import "GearRing.js" as GearRing

// Album art clipped to a rotating gear with a progress ring
Item {
    id: marRoot

    property string artUrl: ""
    property real   pct: 0
    property bool   running: true
    required property color ringColor
    required property color fallbackColor
    required property color iconColor

    property real rotOffset: 0
    // layers at the real on-screen resolution (this sits inside the ×bulgeScale media bulge)
    property real crisp: 1
    readonly property size crispSize: Qt.size(Math.ceil(width * crisp), Math.ceil(height * crisp))
    onVisibleChanged: if (visible) crisp = Crisp.of(marRoot)
    NumberAnimation {
        id: marRotAnim
        target: marRoot
        property: "rotOffset"
        from: 0; to: Math.PI * 2
        duration: 20000
        loops: Animation.Infinite
    }
    Component.onCompleted: { crisp = Crisp.of(marRoot); if (running) marRotAnim.start(); }
    onRunningChanged: {
        if (running) { if (marRotAnim.paused) marRotAnim.resume(); else if (!marRotAnim.running) marRotAnim.start(); }
        else if (marRotAnim.running) marRotAnim.pause();
    }

    Rectangle {
        anchors.fill: parent
        color: marRoot.fallbackColor
        visible: marArtImage.status !== Image.Ready
        layer.enabled: visible
        layer.textureSize: marRoot.crispSize
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: marMaskFrame
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.05
        }
    }
    Text {
        anchors.centerIn: parent
        visible: marArtImage.status !== Image.Ready
        text: "\ue405"
        font.family: "Material Symbols Rounded"
        font.pixelSize: Math.round(marRoot.width * 0.36)
        color: marRoot.iconColor
    }
    Image {
        sourceSize: Qt.size(512, 512)
        id: marArtImage
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        source: marRoot.artUrl
        asynchronous: true
        layer.enabled: true
        layer.textureSize: marRoot.crispSize
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: marMaskFrame
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.05
        }
    }
    Item {
        id: marMaskFrame
        anchors.fill: parent
        clip: true
        visible: false
        layer.enabled: true
        layer.textureSize: marRoot.crispSize
        Canvas {
            id: marMaskCanvas
            width: marRoot.width * 1.5
            height: marRoot.height * 1.5
            anchors.centerIn: parent
            rotation: -marRoot.rotOffset * 180 / Math.PI
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                GearRing.maskGear(ctx, width / 2, height / 2, marRoot.width * 0.38);
            }
            Component.onCompleted: requestPaint()
        }
    }
    Canvas {
        id: marRing
        anchors.fill: parent
        property real pct: marRoot.pct
        Behavior on pct { M3SpringAnim { token: "spatialSlow"; epsilon: 0.002 } }
        property real rotOffset: marRoot.rotOffset
        property color ringColor: m3.ringActive
        property color trackColor: m3.ringTrack
        property real lwK: m3.progressThickness
        onLwKChanged: requestPaint()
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
                Math.max(1.5, m3.ringLw(Math.max(3, 7 * k))), trackColor, ringColor);
        }
        Component.onCompleted: requestPaint()
    }
}
