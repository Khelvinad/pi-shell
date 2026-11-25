import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"

// Settings: windows page (layout, magnet, borders, shadows)
Item {
    id: sdWindowsPage
    anchors.fill: parent
    visible: settingsPopup.activeSection === "windows"
    EPage {
        anchors.fill: parent
        anchors.leftMargin: 24; anchors.rightMargin: 12; anchors.bottomMargin: 16

        WindowsLayoutSection {}

        WindowsMagnetSection {}

        ESection {
            title: tr("sd_win_frame")
            subtitle: tr("sd_win_frame_d")
            icon: "\uf088"
            ESettingRow {
                icon: "\ue91a"; label: tr("border_size"); desc: globalState.borderSize + " px"
                FractionSlider {
                    id: borderSizeTrack
                    Layout.preferredWidth: 280
                    property real displayPct: globalState.borderSize / 10
                    value: displayPct
                    trackH: 14
                    handleHOverride: 20
                    height: 22
                    activeColor: pal.toggleOn
                    inactiveColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
                    steps: Math.max(0, (11) - 1)
                    showBubble: false
                    onFracMoved: (frac) => { var raw = frac * 10; var v=Math.round(raw); setBorderSize(v); }
                }
            }
            ESettingRow {
                icon: "\ue920"; label: tr("corner_rounding"); desc: globalState.cornerRounding + " px"
                FractionSlider {
                    id: cornerRoundingTrack
                    Layout.preferredWidth: 280
                    property real displayPct: globalState.cornerRounding / 50
                    value: displayPct
                    trackH: 14
                    handleHOverride: 20
                    height: 22
                    activeColor: pal.toggleOn
                    inactiveColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
                    steps: Math.max(0, (26) - 1)
                    showBubble: false
                    onFracMoved: (frac) => { var raw = frac * 50; var v=Math.round(raw/2)*2; setCornerRounding(v); }
                }
            }
        }

        ESection {
            title: tr("sd_panel_border")
            subtitle: tr("sd_panel_border_d")
            icon: "\ue3c6"
            ESettingRow {
                icon: "\ue3c6"; label: tr("sd_panel_border_on")
                ESwitch {
                    checked: globalState.panelBorderEnabled
                    onToggled: setPanelBorderEnabled(!globalState.panelBorderEnabled)
                }
            }
            ESettingRow {
                opacity: globalState.panelBorderEnabled ? 1.0 : 0.4
                Behavior on opacity { M3NumberAnim {} }
                icon: "\ue91a"; label: tr("border_size"); desc: globalState.panelBorderSize + " px"
                FractionSlider {
                    Layout.preferredWidth: 280
                    enabled: globalState.panelBorderEnabled
                    value: (globalState.panelBorderSize - 1) / 9
                    trackH: 14
                    handleHOverride: 20
                    height: 22
                    activeColor: pal.toggleOn
                    inactiveColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
                    steps: 9
                    showBubble: false
                    onFracMoved: (frac) => setPanelBorderSize(1 + Math.round(frac * 9))
                }
            }
        }

        ESection {
            title: tr("window_shadows")
            subtitle: tr("sd_win_shadow_d")
            icon: "\ue3f7"
            ESettingRow {
                icon: "\ue3f7"; label: tr("window_shadows")
                ESwitch {
                    checked: globalState.shadowEnabled
                    onToggled: setShadowEnabled(!globalState.shadowEnabled)
                }
            }
            ESettingRow {
                opacity: globalState.shadowEnabled ? 1.0 : 0.4
                icon: "\ue3a5"; label: tr("shadow_thickness"); desc: globalState.shadowRange + " px"
                FractionSlider {
                    id: shadowRangeTrack
                    Layout.preferredWidth: 280
                    enabled: globalState.shadowEnabled
                    property real displayPct: (globalState.shadowRange - 10) / 50
                    property int dotCount: 18
                    value: displayPct
                    trackH: 14
                    handleHOverride: 20
                    height: 22
                    activeColor: pal.toggleOn
                    inactiveColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
                    steps: Math.max(0, (18) - 1)
                    showBubble: false
                    Behavior on opacity { M3NumberAnim {} }
                    onFracMoved: (frac) => { var idx=Math.round(frac*(dotCount-1)); var v=Math.round(10 + (idx/(dotCount-1))*50); setShadowRange(v); }
                }
            }
            ESettingRow {
                opacity: globalState.shadowEnabled ? 1.0 : 0.4
                icon: "\ue91c"; label: tr("shadow_intensity"); desc: globalState.shadowIntensity + " %"
                FractionSlider {
                    id: shadowIntensityTrack
                    Layout.preferredWidth: 280
                    enabled: globalState.shadowEnabled
                    property real displayPct: (globalState.shadowIntensity - 20) / 80
                    value: displayPct
                    trackH: 14
                    handleHOverride: 20
                    height: 22
                    activeColor: pal.toggleOn
                    inactiveColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
                    steps: Math.max(0, (17) - 1)
                    showBubble: false
                    Behavior on opacity { M3NumberAnim {} }
                    onFracMoved: (frac) => { var raw = frac * 80; var v=Math.round(raw/5)*5; setShadowIntensity(20 + v); }
                }
            }
        }

        WindowsShadowSection { id: shellShadowSection;  }
    }
}
