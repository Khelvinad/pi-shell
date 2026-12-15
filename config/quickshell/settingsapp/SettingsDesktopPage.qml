import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../settings"

Item {
    id: settingsDesktopPage
    anchors.fill: parent
    visible: settingsPopup.activeSection === "infinite desktop"
    ScrollView {
        RoundClip { target: infDesktopScrollView }
        id: infDesktopScrollView
        anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.left: parent.left
        anchors.leftMargin: 24; anchors.topMargin: 24; anchors.bottomMargin: 24
        width: parent.width - 36
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ColumnLayout {
            width: infDesktopScrollView.availableWidth
            spacing: 14

            DesktopCanvasGroup { id: desktopCanvasGroup }

            ESection {
                title: "Magnet presets"
                subtitle: "Adjust floating-window snap distance and release resistance without changing your existing bindings or enable/disable preferences."
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    EButton { text: "Subtle"; onClicked: applyAlloyMagnetPreset("subtle") }
                    EButton { text: "Balanced"; onClicked: applyAlloyMagnetPreset("balanced") }
                    EButton { text: "Firm"; onClicked: applyAlloyMagnetPreset("firm") }
                }
                EText { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "Gap " + globalState.magnetGap + " px · Snap " + globalState.magnetSnapDist + " px · Release " + globalState.magnetBreakAway + " px" }
            }

            AlloyWindowZones {}
            ESection {
                title: "Screen-edge drop zones"
                subtitle: "Optional Super+Shift+left drag: left/right halves, corner quarters, top full work area. Hold modifiers until releasing the mouse. Normal Super+drag and edge panning remain unchanged."
                ESettingRow {
                    label: "Enable screen-edge placement"
                    ESwitch { checked: globalState.alloyZoneDrop; onToggled: (v) => {
                        globalState.alloyZoneDrop = v;
                        if (!v) globalState.alloySnapRect = null;
                        savePrefs(); syncMagnetFile();
                    } }
                }
            }
            ESection {
                title: "Live magnet feedback"
                subtitle: "Optional outline while an existing window magnet is snapped. Does not change drag or release behavior."
                ESettingRow {
                    label: "Show live snap outline"
                    ESwitch { checked: globalState.alloySnapPreview; onToggled: (v) => {
                        globalState.alloySnapPreview = v;
                        if (!v) globalState.alloySnapRect = null;
                        savePrefs(); syncMagnetFile();
                    } }
                }
            }

            SettingsGroup {
                Layout.fillWidth: true
                title: tr("inf_group_widgets")
                icon: "\ue30d"
                titleSize: 12; bodySpacing: 12
                expanded: globalState.settingsExpanded["inf_group_widgets"] === true
                onToggled: globalState.toggleSettingsGroup("inf_group_widgets")
                accent: pal.primary; textColor: pal.colorOnSurfVar; lineColor: pal.surfaceVar; hoverColor: pal.surfaceVar
                cardColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.7) : pal.surfaceDeep; cardOpenColor: globalState.glassMode ? ga(pal.surfaceElevated, 0.78) : pal.surfaceElevated; innerColor: globalState.glassMode ? ga(pal.surfaceHigh, 0.82) : pal.surfaceHigh; iconContColor: pal.secondaryCont; titleColor: pal.colorOnSurface; subColor: pal.colorOnSurfVar; bodyFont: globalState.fontSecondary
                titleFont: globalState.fontPrimary; fontScale: globalState.fontScale

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Text {
                            text: "\ue30d"
                            font.family: "Material Symbols Rounded"; font.pixelSize: 16
                            color: pal.primary
                        }
                        Text {
                            text: tr("inf_widgets_d")
                            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                            color: pal.colorOnSurfVar
                            Layout.fillWidth: true
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        height: 32
                        radius: m3.corner(10)
                        color: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
                        Text {
                            anchors.centerIn: parent
                            text: tr("inf_widgets_edit")
                            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                            color: pal.colorOnSurface
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                settingsWindow.closeWin();
                                if (!globalState.desktopEditMode) globalState.toggleDesktopEditMode();
                            }
                        }
                    }
                }
            }
            DesktopParallaxGroup { id: desktopParallaxGroup }
        }
    }
}
