import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"
import "../widgets"
import "Sparkline.js" as Sparkline

// CPU / GPU rings with sparklines and chip rows (temperature, RAM / VRAM, power)
Item {
    id: gamingRings
    visible: gamingWindow.modOn("rings")
    Layout.fillWidth: true
    implicitHeight: ringsRow.implicitHeight

    // ring diameter follows the width (two rings side by side)
    readonly property real ringS: Math.max(140, Math.min(196, (width - 12) / 2))
    function tone(t) { return t < 0 ? m3.outline : t > 85 ? m3.error : t > 70 ? m3.tertiary : m3.primary; }
    function load(p) { return p >= 90 ? m3.error : p >= 75 ? m3.tertiary : m3.primary; }

    RowLayout {
        id: ringsRow
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        spacing: 12
        Repeater {
            id: gmRingRepeater
            model: ["cpu", "gpu"]
            delegate: ColumnLayout {
                id: gmRingCol
                required property string modelData
                required property int index
                readonly property bool isCpu: modelData === "cpu"
                readonly property int pct: isCpu ? globalState.cpuPercent : globalState.gpuPercent
                readonly property int temp: isCpu ? globalState.cpuTemp : globalState.gpuTemp
                readonly property color tempCol: gamingRings.tone(temp)
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 10

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: gamingRings.ringS; Layout.preferredHeight: gamingRings.ringS
                    Spring { id: ringPop; token: "spatialDefault"; target: 1 }
                    Connections {
                        target: gamingWindow
                        function onShownChanged() { if (gamingWindow.shown) { ringPop.snap(0.82); ringPop.target = 1; } }
                    }
                    scale: ringPop.value
                    Canvas {
                        id: gmRingSpark
                        anchors.fill: parent
                        property var values: gmRingCol.isCpu ? gmTelemetry.histCpu : gmTelemetry.histGpu
                        property color lineCol: gamingRings.load(gmRingCol.pct)
                        onValuesChanged: requestPaint()
                        onLineColChanged: requestPaint()
                        onWidthChanged: requestPaint()
                        function spark(ctx, v, cx, cy, rIn) {
                            var bot = cy + rIn, h = bot - cy, w = rIn * 2, n = gmTelemetry.histLen;
                            var step = w / (n - 1), xs = cx - rIn + w - (v.length - 1) * step;
                            var yOf = function (val) { return bot - 2 - Math.max(0, Math.min(1, val / 100)) * (h - 4); };
                            Sparkline.area(ctx, v, xs, step, yOf, bot, cy, Qt.rgba(lineCol.r, lineCol.g, lineCol.b, 0.28), Qt.rgba(lineCol.r, lineCol.g, lineCol.b, 0.03));
                            Sparkline.line(ctx, v, xs, step, yOf, Qt.rgba(lineCol.r, lineCol.g, lineCol.b, 0.6));
                        }
                        onPaint: {
                            var ctx = getContext("2d");
                            ctx.reset();
                            var v = values || [];
                            if (v.length < 2) return;
                            var s = Math.min(width, height), cx = width / 2, cy = height / 2;
                            var lw = m3.ringLw(Math.max(4, s * 0.045));
                            var rIn = (s / 2 - lw / 2 - 1) * 0.91 - lw * 1.6;
                            ctx.save();
                            ctx.beginPath();
                            ctx.arc(cx, cy, rIn, 0, Math.PI * 2);
                            ctx.clip();
                            spark(ctx, v, cx, cy, rIn);
                            ctx.restore();
                        }
                    }
                    StatGearRing {
                        id: gmRing
                        anchors.fill: parent
                        pct: Math.max(0, gmRingCol.pct) / 100
                        label: gmRingCol.isCpu ? tr("cpu_lbl") : tr("gpu_lbl")
                        valueText: gmRingCol.pct >= 0 ? gmRingCol.pct + "%" : tr("gm_na")
                        phaseOffset: gmRingCol.isCpu ? 0.0 : 2.4
                        running: gamingWindow.shown && !gamingWindow.animating && !globalState.wpFullscreenActive
                        ringColor: gmRingCol.pct >= 90 ? m3.error : m3.primary
                        trackColor: ringTrackColor()
                        labelColor: m3.inkSurfaceVariant
                        valueColor: m3.inkSurface
                    }
                }

                // chips under the ring, one centred row (a centred Flow wrapped itself)
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 5
                    readonly property var extra: {
                        var a = [];
                        // CPU: RAM lives in its own tile now; GPU: VRAM + power
                        if (!gmRingCol.isCpu && gamingWindow.modOn("gpuExtra") && globalState.gpuLactOk) {
                            if (globalState.gpuVramUsedMb >= 0)
                                a.push({ icon: "memory", text: (globalState.gpuVramUsedMb / 1024).toFixed(1) + (globalState.gpuVramTotalMb > 0 ? "/" + (globalState.gpuVramTotalMb / 1024).toFixed(0) : "") + " GB" });
                            if (globalState.gpuPowerW >= 0) a.push({ icon: "bolt", text: Math.round(globalState.gpuPowerW) + " W" });
                        }
                        return a;
                    }
                    Rectangle {
                        height: 28
                        width: tRow.implicitWidth + 14
                        radius: m3.cCtl(10)
                        color: ga(gmRingCol.tempCol, 0.2)
                        Behavior on color { M3ColorAnim { ms: m3.durSlow } }
                        Row {
                            id: tRow
                            anchors.centerIn: parent
                            spacing: 4
                            EIcon { anchors.verticalCenter: parent.verticalCenter; name: "thermostat"; size: 16; color: gmRingCol.tempCol }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: gmRingCol.temp >= 0 ? gmRingCol.temp + "°C" : "—°C"
                                font.family: globalState.fontPrimary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Bold
                                font.features: { "tnum": 1 }
                                color: m3.inkSurface
                            }
                        }
                    }
                    Repeater {
                        model: parent.extra
                        Rectangle {
                            required property var modelData
                            height: 28
                            width: eRow.implicitWidth + 14
                            radius: m3.cCtl(10)
                            color: "transparent"
                            border.width: 1
                            border.color: m3.outlineVariant
                            Row {
                                id: eRow
                                anchors.centerIn: parent
                                spacing: 4
                                EIcon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; size: 15; color: m3.inkSurfaceVariant }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.text
                                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                                    font.features: { "tnum": 1 }
                                    color: m3.inkSurface
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
