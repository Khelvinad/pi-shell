import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Overview: load average against the core count, then CPU / GPU / memory / disk gauges
WxPage {
    id: op
    property bool vert: false
    readonly property var sx: globalState.sysExtra || ({})
    readonly property int cores: sx.cores ? sx.cores.length : 0
    readonly property var load: sx.load || []
    readonly property real ramTotalMb: sx.memTotal > 0 ? sx.memTotal : (globalState.ramPercent > 0 ? globalState.ramUsedMb * 100 / globalState.ramPercent : 0)
    function gb(mb) { return (mb / 1024).toFixed(1); }

    Item {
        id: loadBox
        width: parent.width
        height: 58
        opacity: op.st(0)
        transform: Translate { y: (1 - op.st(0)) * 12 }
        Row {
            spacing: 6
            Text {
                text: tr("mon_load")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                color: m3.inkSurfaceVariant
            }
            Text {
                text: op.load.length ? op.load.map(function (v) { return v.toFixed(2); }).join(" · ") : "—"
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Bold
                color: m3.inkSurface
            }
        }
        Text {
            anchors.right: parent.right
            visible: op.cores > 0 && !op.vert
            text: tr("mon_cores").replace("%1", op.cores)
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
            color: m3.inkSurfaceVariant
        }
        EWavyLinear {
            y: 22
            width: parent.width
            readonly property real f: op.cores > 0 && op.load.length ? op.load[0] / op.cores : 0
            value: Math.min(1, f) * op.st(0)
            active: f >= 1 ? m3.error : f >= 0.7 ? m3.tertiary : m3.primary
            track: m3.cardTileHi
            running: op.shown
        }
    }

    GridLayout {
        y: loadBox.height + 10
        width: parent.width
        height: parent.height - y
        columns: op.vert ? 2 : 4
        rowSpacing: 10; columnSpacing: 10
        uniformCellWidths: true
        uniformCellHeights: true

        WxGaugeCard {
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: op.st(1)
            title: "CPU"
            value: globalState.cpuPercent + "%"
            sub: (op.sx.mhz > 0 ? (op.sx.mhz / 1000).toFixed(1) + " GHz" : "") + (globalState.cpuTemp >= 0 ? (op.sx.mhz > 0 ? " · " : "") + globalState.cpuTemp + "°C" : "")
            MonRing { anchors.fill: parent; value: globalState.cpuPercent / 100 * op.st(1); tint: m3.primary; icon: "" }
        }
        WxGaugeCard {
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: op.st(2)
            title: "GPU"
            value: globalState.gpuPercent >= 0 ? globalState.gpuPercent + "%" : "—"
            sub: globalState.gpuTemp >= 0 ? globalState.gpuTemp + "°C" : ""
            MonRing { anchors.fill: parent; value: Math.max(0, globalState.gpuPercent) / 100 * op.st(2); tint: m3.tertiary; icon: "" }
        }
        WxGaugeCard {
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: op.st(3)
            title: tr("mon_memory")
            value: globalState.ramPercent + "%"
            sub: op.gb(globalState.ramUsedMb) + " GB"
            MonRing { anchors.fill: parent; value: globalState.ramPercent / 100 * op.st(3); tint: m3.secondary; icon: "" }
        }
        WxGaugeCard {
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: op.st(4)
            title: tr("mon_disk")
            value: globalState.diskPercent + "%"
            sub: globalState.diskUsedStr !== "" ? globalState.diskUsedStr + " / " + globalState.diskTotalStr.trim() : ""
            MonRing { anchors.fill: parent; value: globalState.diskPercent / 100 * op.st(4); tint: m3.primary; icon: "" }
        }
    }
}
