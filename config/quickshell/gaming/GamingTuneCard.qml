import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"

// Docked "Settings" card: performance profile + volume / brightness, each behind its module toggle
Rectangle {
    id: tune
    visible: gamingWindow.modOn("perf") || gamingWindow.modOn("sliders")
    Layout.fillWidth: true
    implicitHeight: tuneCol.implicitHeight + 32
    radius: m3.cPanel(28)
    color: globalState.glassMode ? ga(m3.surfaceContainer, 0.6) : m3.surfaceContainer

    ColumnLayout {
        id: tuneCol
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.margins: 16
        spacing: 14
        Text {
            text: tr("gm_sec_tune")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
            color: m3.inkSurfaceVariant
        }
        GamingPerfCard { id: gmPerfCard }
        GamingSlidersCard { id: gamingSlidersCard }
    }
}
