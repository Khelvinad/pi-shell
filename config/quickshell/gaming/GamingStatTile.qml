import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"
import "Sparkline.js" as Sparkline

// Monitor card stat tile (fps, ram, ping, cpu, gpu): value, detail and a history curve, tone by value
Rectangle {
    id: tile
    required property string key
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: 104
    radius: m3.cWidget(20)
    color: m3.surfaceContainerHigh

    readonly property bool isFps: key === "fps"
    readonly property bool isPing: key === "ping"
    readonly property real value: isFps ? (globalState.gamingFpsLive ? globalState.gamingFps : -1)
        : key === "cpu" ? globalState.cpuPercent
        : key === "gpu" ? globalState.gpuPercent
        : key === "ram" ? globalState.ramPercent
        : (globalState.gamingPingLost ? -1 : globalState.gamingPingMs)
    readonly property var hist: key === "cpu" ? gmTelemetry.histCpu : key === "gpu" ? gmTelemetry.histGpu
        : key === "ram" ? gmTelemetry.histRam : isFps ? gmTelemetry.histFps : gmTelemetry.histPing
    readonly property color tone: {
        if (isFps) return value < 0 ? m3.outline : value < 30 ? m3.error : value < 55 ? m3.tertiary : m3.primary;
        if (isPing) return (globalState.gamingPingLost || value > 120) ? m3.error : value > 60 ? m3.tertiary : m3.primary;
        return value >= 90 ? m3.error : value >= 75 ? m3.tertiary : m3.primary;
    }
    Spring { id: cnt; token: "spatialDefault"; eps: 0.2; target: Math.max(0, tile.value) }

    readonly property string label: isFps ? "FPS" : key === "cpu" ? tr("cpu_lbl") : key === "gpu" ? tr("gpu_lbl")
        : key === "ram" ? tr("gm_ram") : tr("gm_ping")
    readonly property string icon: isFps ? "speed" : key === "ram" ? "memory_alt" : isPing ? "network_ping" : "memory"
    readonly property string valueText: {
        if (isFps) return value < 0 ? "—" : Math.round(cnt.value);
        if (isPing) return globalState.gamingPingLost ? tr("gm_lost") : value < 0 ? "—" : Math.round(cnt.value);
        return value < 0 ? "—" : Math.round(cnt.value);
    }
    readonly property string unit: isFps ? "" : isPing ? (globalState.gamingPingLost || value < 0 ? "" : "ms") : (value < 0 ? "" : "%")
    readonly property string detail: {
        if (isFps) return value >= 0 && globalState.gamingFrametime >= 0 ? globalState.gamingFrametime.toFixed(1) + " ms" : "Shift+F2";
        if (key === "ram") return (globalState.ramUsedMb / 1024).toFixed(1) + " GB";
        if (isPing) return gmTelemetry.pingHost;
        var t = key === "cpu" ? globalState.cpuTemp : globalState.gpuTemp;
        return t >= 0 ? t + "°C" : "";
    }

    Row {
        x: 12; y: 10
        spacing: 5
        EIcon { anchors.verticalCenter: parent.verticalCenter; name: tile.icon; size: 15; color: tile.tone }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: tile.label
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Bold
            color: m3.inkSurfaceVariant
        }
    }
    Row {
        x: 12; y: 28
        spacing: 3
        Text {
            id: big
            text: tile.valueText
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(24 * globalState.fontScale); font.weight: Font.Bold
            font.features: { "tnum": 1 }
            color: m3.inkSurface
        }
        Text {
            y: big.baselineOffset - baselineOffset
            text: tile.unit
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
            color: m3.inkSurfaceVariant
        }
    }
    Text {
        x: 12; y: 60
        width: tile.width - 24
        text: tile.detail
        elide: Text.ElideRight
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Medium
        font.features: { "tnum": 1 }
        color: m3.inkSurfaceVariant
    }
    Canvas {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.leftMargin: 10; anchors.rightMargin: 10; anchors.bottomMargin: 8
        height: 22
        property var values: tile.hist
        property color lineCol: tile.tone
        onValuesChanged: requestPaint()
        onLineColChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var v = values || [];
            if (v.length < 2) return;
            var maxV = 100;
            if (tile.isFps || tile.isPing) { maxV = tile.isFps ? 60 : 50; for (var q = 0; q < v.length; q++) if (v[q] > maxV) maxV = v[q]; maxV *= 1.15; }
            var h = height, step = width / (gmTelemetry.histLen - 1), x0 = width - (v.length - 1) * step;
            var yOf = function (val) { return h - 1 - Math.max(0, Math.min(1, val / maxV)) * (h - 3); };
            Sparkline.area(ctx, v, x0, step, yOf, h, 0, Qt.rgba(lineCol.r, lineCol.g, lineCol.b, 0.30), Qt.rgba(lineCol.r, lineCol.g, lineCol.b, 0.02));
            Sparkline.line(ctx, v, x0, step, yOf, lineCol);
        }
    }
}
