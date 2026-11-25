import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"

// Docked "Monitor" card: CPU/GPU rings with chips, then a row of stat tiles
Rectangle {
    id: gmHero
    readonly property var tileKeys: globalState.gamingMetricKeys.filter(function (k) {
        return !gamingWindow.modOn("rings") || (k !== "cpu" && k !== "gpu");
    })
    readonly property bool hasFps: tileKeys.indexOf("fps") >= 0
    visible: !gamingWindow.floatLayout && (gamingWindow.modOn("rings") || tileKeys.length > 0)
    Layout.fillWidth: true
    implicitHeight: heroCol.implicitHeight + 32
    radius: m3.cPanel(28)
    color: globalState.glassMode ? ga(m3.surfaceContainer, 0.6) : m3.surfaceContainer

    ColumnLayout {
        id: heroCol
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.margins: 16
        spacing: 14

        Text {
            text: tr("gm_sec_monitor")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
            color: m3.inkSurfaceVariant
        }

        GamingRings { id: gamingRings }

        GridLayout {
            visible: gmHero.tileKeys.length > 0
            Layout.fillWidth: true
            columns: Math.min(3, gmHero.tileKeys.length)
            columnSpacing: 8; rowSpacing: 8
            Repeater {
                model: gmHero.tileKeys
                GamingStatTile { required property string modelData; key: modelData }
            }
        }
    }
}
