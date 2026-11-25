import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../settings"
import "../panels"

Item {
    id: settingsRecordingPage
    anchors.fill: parent
    visible: settingsPopup.activeSection === "screen record"
    onVisibleChanged: if (visible && !recDetectProcess.running) recDetectProcess.running = true
    Component.onCompleted: if (visible && !recDetectProcess.running) recDetectProcess.running = true

    ScrollView {
        RoundClip { target: recSettingsScrollView }
        id: recSettingsScrollView
        anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.left: parent.left
        anchors.leftMargin: 24; anchors.topMargin: 24; anchors.bottomMargin: 24
        width: parent.width - 36
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        ColumnLayout {
            width: recSettingsScrollView.availableWidth
            spacing: 8

            RecordingStatusCard { id: recStatusCard;  }

            SettingsGroup {
                Layout.fillWidth: true
                title: tr("rec_group_video")
                icon: "\ue04b"
                titleSize: 12; bodySpacing: 12
                expanded: globalState.settingsExpanded["rec_group_video"] === true
                onToggled: globalState.toggleSettingsGroup("rec_group_video")
                accent: pal.primary; textColor: pal.colorOnSurfVar; lineColor: pal.surfaceVar; hoverColor: pal.surfaceVar
            cardColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.7) : pal.surfaceDeep; cardOpenColor: globalState.glassMode ? ga(pal.surfaceElevated, 0.78) : pal.surfaceElevated; innerColor: globalState.glassMode ? ga(pal.surfaceHigh, 0.82) : pal.surfaceHigh; iconContColor: pal.secondaryCont; titleColor: pal.colorOnSurface; subColor: pal.colorOnSurfVar; bodyFont: globalState.fontSecondary
                titleFont: globalState.fontPrimary; fontScale: globalState.fontScale

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Text { text: "\ue9e4"; font.family: "Material Symbols Rounded"; font.pixelSize: 16; color: pal.primary }
                        Text {
                            Layout.fillWidth: true
                            text: tr("rec_fps")
                            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                            color: pal.colorOnSurfVar
                        }
                        Text {
                            text: globalState.recFps + " fps"
                            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
                            color: pal.muted
                        }
                    }
                    SegmentedPill {
                        Layout.fillWidth: true
                        options: [24, 30, 60, 120, 144].map(function (f) { return { value: f, label: f + "" }; })
                        current: globalState.recFps
                        onPicked: (v) => setRecFps(v)
                        trackColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
                        selectedColor: pal.primary
                        textColor: pal.colorOnSurfVar
                        selectedTextColor: pal.colorOnPrimary
                        iconColor: pal.primary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Text { text: "\ue30c"; font.family: "Material Symbols Rounded"; font.pixelSize: 16; color: pal.primary }
                        Text {
                            Layout.fillWidth: true
                            text: tr("rec_resolution")
                            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                            color: pal.colorOnSurfVar
                        }
                    }
                    SegmentedPill {
                        Layout.fillWidth: true
                        fontSize: Math.round(11 * globalState.fontScale)
                        options: [{ value: "native", label: tr("rec_native") },
                                  { value: "2160",   label: "4K" },
                                  { value: "1440",   label: "1440p" },
                                  { value: "1080",   label: "1080p" },
                                  { value: "720",    label: "720p" }]
                        current: globalState.recResolution
                        onPicked: (v) => setRecResolution(v)
                        trackColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
                        selectedColor: pal.primary
                        textColor: pal.colorOnSurfVar
                        selectedTextColor: pal.colorOnPrimary
                        iconColor: pal.primary
                    }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: tr("rec_res_note") + " " + tr("rec_apply_note")
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
                        color: pal.mutedDeep
                    }
                }
            }

            RecordingOpenGroup { id: recOpenGroup;  }
        }
    }
}
