import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"
import "../widgets"
import "../ui/SvgPaths.js" as SvgPaths

Item {
    id: battContent
    property alias battPerfBox: battPerfBox
    width: battBulgePopup.natW
    x: barEdges.bhVert ? (barEdges.bhAtLeft ? 0 : parent.width - width) : (parent.width - width) / 2
    height: battBulgePopup.natDepth
    scale: unifiedFrame.bulgeScale
    transformOrigin: barEdges.bulgeOrigin
    y: barEdges.bhVert ? (parent.height - height) / 2 : (barEdges.bhAtBottom ? parent.height - height : 0)

    RowLayout {
        visible: !globalState.hasBattery
        x: 16; width: battBulgePopup.natW - 32
        y: (battBulgePopup.topH - height) / 2
        spacing: 12
        Item {
            Layout.preferredWidth: 44; Layout.preferredHeight: 44
            Spring { id: battAcSpin; target: battBulgePopup.isOpen ? 0 : -90; token: "spatialDefault"; eps: 0.05 }
            MShape {
                anchors.fill: parent
                inset: 1.0
                from: "SoftBurst"; to: "SoftBurst"
                rotation: battAcSpin.value
                fill: ga(pal.primary, 0.18)
            }
            Text {
                anchors.centerIn: parent
                text: "\ue63c"
                font.family: "Material Symbols Rounded"; font.pixelSize: 22
                color: pal.primary
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: tr("batt_ac_title")
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(14 * globalState.fontScale); font.weight: Font.Bold
                color: pal.colorOnSurface
                elide: Text.ElideRight; Marquee {}
            }
            Text {
                Layout.fillWidth: true
                text: tr("batt_ac_body")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
                color: pal.colorOnSurfVar
                elide: Text.ElideRight; Marquee {}
            }
        }
    }
    ShapeGauge {
        id: battGauge
        visible: globalState.hasBattery
        x: 16
        y: (battBulgePopup.topH - height) / 2
        width: 100; height: 100
        shapePath: SvgPaths.battery
        fillMin: 13; fillMax: 96
        pct: globalState.batteryPercent / 100
        glassEmpty: globalState.glassMode
        waveEffect: true
        wavePhase: battBulgePopup.isOpen ? globalState.wavePhase : 0
        fillColor: battBulgePopup.accent
        emptyColor: pal.surfaceDeep
        outlineColor: pal.mutedDeep
        Behavior on fillColor { M3ColorAnim {} }
    }
    Text {
        visible: globalState.hasBattery && (globalState.batteryCharging || globalState.batteryPlugged)
        x: battGauge.x + (battGauge.width - width) / 2
        y: battGauge.y + battGauge.height * 0.545 - height / 2
        text: ""
        font.family: "Material Symbols Rounded"; font.pixelSize: 26
        color: globalState.batteryPercent >= 45 ? pal.colorOnPrimary : pal.colorOnSurface
    }

    ColumnLayout {
        visible: globalState.hasBattery
        x: battGauge.x + battGauge.width + 12
        width: battBulgePopup.natW - x - 18
        y: (battBulgePopup.topH - height) / 2
        spacing: 0
        Text {
            Layout.fillWidth: true
            text: tr("batt_title")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
            color: pal.colorOnSurfVar
        }
        Text {
            Layout.fillWidth: true
            text: globalState.batteryPercent + "%"
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(40 * globalState.fontScale); font.weight: Font.Bold
            color: battBulgePopup.low ? pal.error : pal.colorOnSurface
            Behavior on color { M3ColorAnim {} }
        }
        Rectangle {
            Layout.topMargin: 4
            Layout.preferredHeight: 22
            Layout.preferredWidth: battStatusRow.implicitWidth + 18
            radius: m3.cBar(11)
            color: ga(battBulgePopup.accent, 0.18)
            RowLayout {
                id: battStatusRow
                anchors.centerIn: parent
                spacing: 4
                FadeIcon {
                    text: globalState.batteryCharging || globalState.batteryPlugged ? ""
                    : battBulgePopup.low ? "" : ""
                    font.family: "Material Symbols Rounded"; font.pixelSize: 13
                    color: battBulgePopup.accent
                }
                Text {
                    text: battBulgePopup.statusText
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Bold
                    color: battBulgePopup.accent
                }
            }
        }
        Text {
            Layout.fillWidth: true
            Layout.topMargin: 5
            visible: battBulgePopup.timeText !== ""
            text: battBulgePopup.timeText
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
            color: pal.colorOnSurfVar
            elide: Text.ElideRight; Marquee {}
        }
    }

    Column {
        id: battPerfBox
        x: 16; y: battBulgePopup.topH
        width: battBulgePopup.natW - 32
        spacing: 6
        Text {
            text: tr("batt_power") + (globalState.perfApplying ? " · " + tr("gm_perf_applying") : "")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Medium
            color: pal.colorOnSurfVar
        }
        SegmentedPill {
            width: parent.width
            segHeight: 36
            fontSize: Math.round(11 * globalState.fontScale)
            iconSize: 15
            options: [{ value: "low",    icon: "\uea35", label: "Low" },
            { value: "medium", icon: "\ueaf6", label: "Medium" },
            { value: "high",   icon: "\uea0b", label: "High" }]
            current: globalState.perfProfile
            onPicked: (v) => gamingWindow.setPerfProfile(v)
            trackColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
            selectedColor: pal.primary
            textColor: pal.colorOnSurfVar
            selectedTextColor: pal.colorOnPrimary
            iconColor: pal.primary
        }
    }
}
