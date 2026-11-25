import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// GPU: name + usage, VRAM, power, temperatures, fan and clocks (LACT data); usage/temp only without it
WxPage {
    id: gp
    property bool vert: false
    readonly property bool lact: globalState.gpuLactOk
    function heat(t) { return t >= 85 ? m3.error : t >= 70 ? m3.tertiary : m3.primary; }

    Item {
        id: gpuHead
        width: parent.width
        height: 26
        opacity: gp.st(0)
        Row {
            spacing: 6
            anchors.verticalCenter: parent.verticalCenter
            EIcon { anchors.verticalCenter: parent.verticalCenter; name: ""; size: 18; color: m3.tertiary }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, gpuHead.width - 30)
                text: globalState.gpuName !== "" ? globalState.gpuName : (globalState.fetchGPU !== "" ? globalState.fetchGPU : "GPU")
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Bold
                color: m3.inkSurface
                elide: Text.ElideRight; Marquee {}
            }
        }
    }
    Text {
        visible: !gp.lact
        y: gpuHead.height + 4
        text: tr("mon_no_gpu")
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
        color: m3.inkSurfaceVariant
    }

    GridLayout {
        y: gpuHead.height + (gp.lact ? 8 : 26)
        width: parent.width
        height: parent.height - y
        columns: gp.vert ? 2 : 3
        rowSpacing: 8; columnSpacing: 8
        uniformCellWidths: true
        uniformCellHeights: true

        MonMeterTile {
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: gp.st(1)
            icon: ""; title: tr("mon_usage"); tint: m3.tertiary
            value: globalState.gpuPercent >= 0 ? globalState.gpuPercent + "%" : "—"
            frac: globalState.gpuPercent >= 0 ? globalState.gpuPercent / 100 : -1
        }
        MonMeterTile {
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: gp.st(1.5)
            icon: ""; title: tr("mon_temp")
            tint: gp.heat(globalState.gpuTemp)
            value: globalState.gpuTemp >= 0 ? globalState.gpuTemp + "°C" : "—"
            sub: globalState.gpuTempJunction >= 0 ? tr("mon_hotspot") + " " + globalState.gpuTempJunction + "°C"
                 + (globalState.gpuTempMem >= 0 ? " · VRAM " + globalState.gpuTempMem + "°C" : "") : ""
            frac: globalState.gpuTemp >= 0 ? globalState.gpuTemp / 100 : -1
        }
        MonMeterTile {
            visible: gp.lact
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: gp.st(2)
            icon: ""; title: "VRAM"; tint: m3.secondary
            value: globalState.gpuVramUsedMb >= 0 ? (globalState.gpuVramUsedMb / 1024).toFixed(1) + " GB" : "—"
            sub: globalState.gpuVramTotalMb > 0 ? "/ " + (globalState.gpuVramTotalMb / 1024).toFixed(1) + " GB" : ""
            frac: globalState.gpuVramTotalMb > 0 ? globalState.gpuVramUsedMb / globalState.gpuVramTotalMb : -1
        }
        MonMeterTile {
            visible: gp.lact
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: gp.st(2.5)
            icon: ""; title: tr("mon_power"); tint: m3.primary
            value: globalState.gpuPowerW >= 0 ? Math.round(globalState.gpuPowerW) + " W" : "—"
            sub: globalState.gpuPowerCapW > 0 ? "/ " + Math.round(globalState.gpuPowerCapW) + " W" : ""
            frac: globalState.gpuPowerCapW > 0 ? globalState.gpuPowerW / globalState.gpuPowerCapW : -1
        }
        MonMeterTile {
            visible: gp.lact
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: gp.st(3)
            icon: ""; title: tr("mon_fan"); tint: m3.secondary
            value: globalState.gpuFanPercent >= 0 ? globalState.gpuFanPercent + "%" : "—"
            sub: globalState.gpuFanRpm >= 0 ? globalState.gpuFanRpm + " RPM" : ""
            frac: globalState.gpuFanPercent >= 0 ? globalState.gpuFanPercent / 100 : -1
        }
        MonMeterTile {
            visible: gp.lact
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: gp.st(3.5)
            icon: ""; title: tr("mon_clock"); tint: m3.primary
            value: globalState.gpuClockMhz >= 0 ? globalState.gpuClockMhz + " MHz" : "—"
            sub: globalState.gpuVramClockMhz >= 0 ? "VRAM " + globalState.gpuVramClockMhz + " MHz" : ""
        }
    }
}
