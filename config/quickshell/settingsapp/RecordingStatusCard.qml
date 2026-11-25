import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"
import "../settings"
import "../panels"

Rectangle {
    Layout.fillWidth: true
    implicitHeight: recStatusRow.implicitHeight + 40
    radius: m3.corner(32)
    color: globalState.glassMode ? ga(pal.surfacePop, 0.78) : pal.surfacePop

    GridLayout {
        id: recStatusRow
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.margins: 20
        columns: 2
        columnSpacing: 16; rowSpacing: 16

        Item {
            width: 48; height: 48
            RecIndicator {
                anchors.fill: parent
                size: 48
                active: globalState.recBusy
                running: settingsWindow.winOpen
                idleColor: pal.secondaryCont
            }
            Text {
                anchors.centerIn: parent
                text: "\ue04b"
                font.family: "Material Symbols Rounded"; font.pixelSize: 22
                color: globalState.recBusy ? "#FFFFFF" : pal.colorOnSurface
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: !globalState.recBusy ? tr("rec_idle")
                      : globalState.recSaving ? tr("rec_saving")
                      : (globalState.recPaused ? tr("rec_paused") : tr("rec_recording")) + " · " + globalState.recFmt(globalState.recElapsedMs)
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(16 * globalState.fontScale); font.weight: Font.DemiBold
                color: pal.colorOnSurface
                elide: Text.ElideRight; Marquee {}
            }
            Text {
                Layout.fillWidth: true
                text: globalState.recBackendAvail === "gsr" ? tr("rec_backend") + ": gpu-screen-recorder"
                    : globalState.recBackendAvail === "wf"  ? tr("rec_backend") + ": wf-recorder"
                    : globalState.recBackendAvail === "none" ? tr("rec_err_nobin") : " "
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
                color: globalState.recBackendAvail === "none" ? pal.error : pal.muted
                elide: Text.ElideRight; Marquee {}
            }
        }
        Rectangle {
            Layout.columnSpan: 2
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            radius: m3.corner(24)
            opacity: globalState.recBackendAvail === "none" && !globalState.recBusy ? 0.5 : 1
            color: globalState.recBusy ? ga(pal.error, 0.18) : pal.primary
            Behavior on color { M3ColorAnim {} }
            Text {
                id: recStartTxt
                anchors.centerIn: parent
                text: globalState.recBusy ? tr("rec_stop") : tr("rec_start")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.DemiBold
                color: globalState.recBusy ? pal.error : pal.colorOnPrimary
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                enabled: globalState.recBusy || globalState.recBackendAvail !== "none"
                onClicked: {
                    if (!globalState.recBusy) settingsWindow.closeWin();
                    globalState.recToggle();
                }
            }
        }
    }
}
