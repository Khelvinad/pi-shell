import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../widgets/GearRing.js" as GearRing

Item {
    id: ncMediaArtWrap
    anchors.left: parent.left
    anchors.leftMargin: 10
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(260, parent.height - 16)
    height: width

    property real rotOffset: 0
    NumberAnimation {
        id: ncMediaArtRotAnim
        target: ncMediaArtWrap
        property: "rotOffset"
        from: 0; to: Math.PI * 2
        duration: 20000
        loops: Animation.Infinite
        paused: !ncMediaCard.live
    }
    Component.onCompleted: ncMediaArtRotAnim.start()

    Rectangle {
        id: ncMediaArtFallback
        anchors.fill: parent
        color: globalState.glassMode ? ga(pal.surface, 0.6) : pal.surface
        visible: ncMediaArtImage.status !== Image.Ready
        layer.enabled: visible
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: ncMediaArtMaskFrame
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.05
        }
    }

    Text {
        anchors.centerIn: parent
        visible: ncMediaArtImage.status !== Image.Ready
        text: "\ue405"
        font.family: "Material Symbols Rounded"
        font.pixelSize: Math.round(ncMediaArtWrap.width * 0.38)
        color: globalState.glassMode ? ga(pal.colorOnSurfVar, 0.7) : pal.colorOnSurfVar
    }

    Image {
        sourceSize: Qt.size(512, 512)
        id: ncMediaArtImage
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        source: globalState.mediaArtUrl
        asynchronous: true
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: ncMediaArtMaskFrame
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.05
        }
    }

    Item {
        id: ncMediaArtMaskFrame
        anchors.fill: parent
        clip: true
        visible: false
        layer.enabled: true

        Canvas {
            id: ncMediaArtMaskCanvas
            width: ncMediaArtWrap.width * 1.5
            height: ncMediaArtWrap.height * 1.5
            anchors.centerIn: parent
            rotation: -ncMediaArtWrap.rotOffset * 180 / Math.PI
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                GearRing.maskGear(ctx, width / 2, height / 2, ncMediaArtWrap.width * 0.38);
            }
            Component.onCompleted: requestPaint()
        }
    }

    Canvas {
        readonly property string _palSig: "" + pal.primary
        on_PalSigChanged: requestPaint()
        id: ncMediaArtRing
        anchors.fill: parent
        property real pct: globalState.mediaPosition
        Behavior on pct { M3SpringAnim { token: "spatialSlow"; epsilon: 0.002 } }
        property real rotOffset: ncMediaArtWrap.rotOffset
        property color trackColor: ringTrackColor()
        onTrackColorChanged: requestPaint()
        property real lwK: m3.progressThickness
        onLwKChanged: requestPaint()
        onPctChanged: requestPaint()
        onRotOffsetChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            GearRing.progressRing(ctx, width / 2, height / 2, Math.min(width, height) * 0.42, pct, rotOffset, 14,
                m3.ringLw(7), ncMediaArtRing.trackColor, m3.ringActive);
        }
        Component.onCompleted: requestPaint()
    }
}
