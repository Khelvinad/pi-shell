import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../widgets/GearRing.js" as GearRing

Item {
    id: musicArtWrap
    visible: globalState.musicShowAlbumArt
    Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
    Layout.row: 0
    Layout.column: 0
    Layout.rowSpan: musicWidgetRoot.isWide ? 3 : 1
    width: musicWidgetColumn.artSize; height: musicWidgetColumn.artSize
    Layout.preferredWidth: musicWidgetColumn.artSize
    Layout.preferredHeight: musicWidgetColumn.artSize

    property real rotOffset: 0
    NumberAnimation {
        id: musicArtRotAnim
        target: musicArtWrap
        property: "rotOffset"
        from: 0; to: Math.PI * 2
        duration: 20000
        loops: Animation.Infinite
        running: true
        paused: globalState.mediaStatus !== "Playing" || !globalState.musicWidgetEnabled || globalState.lockScreenActive
                || globalState.wpFullscreenActive
    }

    Rectangle {
        id: musicArtFallback
        anchors.fill: parent
        color: globalState.glassMode ? ga(pal.surface, 0.6) : pal.surface
        visible: musicArtImage.status !== Image.Ready
        layer.enabled: visible
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: musicArtMaskFrame
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.05
        }
    }

    Text {
        anchors.centerIn: parent
        visible: musicArtImage.status !== Image.Ready
        text: "\ue405"
        font.family: "Material Symbols Rounded"
        font.pixelSize: Math.max(16, Math.round(musicArtWrap.width * 0.39))
        color: globalState.glassMode ? ga(pal.colorOnSurfVar, 0.7) : pal.colorOnSurfVar
    }

    Image {
        sourceSize: Qt.size(512, 512)
        id: musicArtImage
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        source: globalState.mediaArtUrl
        asynchronous: true
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: musicArtMaskFrame
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.05
        }
    }

    Item {
        id: musicArtMaskFrame
        anchors.fill: parent
        clip: true
        visible: false
        layer.enabled: true

        Canvas {
            id: musicArtMaskCanvas
            width: musicArtWrap.width * 1.5
            height: musicArtWrap.height * 1.5
            anchors.centerIn: parent
            rotation: -musicArtWrap.rotOffset * 180 / Math.PI
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                GearRing.maskGear(ctx, width / 2, height / 2, musicArtWrap.width * 0.38);
            }
            Component.onCompleted: requestPaint()
        }
    }

    Canvas {
        readonly property string _palSig: "" + pal.primary
        on_PalSigChanged: requestPaint()
        id: musicProgressRing
        anchors.fill: parent
        property real pct: globalState.mediaPosition
        Behavior on pct { M3SpringAnim { token: "spatialSlow"; epsilon: 0.002 } }
        property real rotOffset: musicArtWrap.rotOffset
        onPctChanged: requestPaint()
        onRotOffsetChanged: requestPaint()
        property color trackColor: ringTrackColor()
        onTrackColorChanged: requestPaint()
        property real lwK: m3.progressThickness
        onLwKChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            var k = Math.min(width, height) / 248;
            GearRing.progressRing(ctx, width / 2, height / 2, Math.min(width, height) * 0.42, pct, rotOffset, 14 * k,
                Math.max(1.5, m3.ringLw(7 * k)), musicProgressRing.trackColor, m3.ringActive);
        }
        Component.onCompleted: requestPaint()
    }
}
