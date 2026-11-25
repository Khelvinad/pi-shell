import QtQuick
import QtQuick.Layouts
import "../ui"
import "../settings"
import "../services/wp-trans.js" as WpTrans

// Settings → Wallpaper: awww transition type, angle/point, duration, curve and frame rate with a live preview
SettingsGroup {
    id: wtg
    readonly property string type: globalState.wpTransType
    Layout.fillWidth: true
    title: tr("wpt_group")
    summary: tr("wpt_t_" + type) + (WpTrans.usesCurve(type) ? " · " + globalState.wpTransDuration.toFixed(2) + " s" : "")
    icon: "animation"
    titleSize: 12; bodySpacing: 12
    expanded: globalState.settingsExpanded["wpt_group"] === true
    onToggled: globalState.toggleSettingsGroup("wpt_group")
    accent: pal.primary; textColor: pal.colorOnSurfVar; lineColor: pal.surfaceVar; hoverColor: pal.surfaceVar
    cardColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.7) : pal.surfaceDeep; cardOpenColor: globalState.glassMode ? ga(pal.surfaceElevated, 0.78) : pal.surfaceElevated; innerColor: globalState.glassMode ? ga(pal.surfaceHigh, 0.82) : pal.surfaceHigh; iconContColor: pal.secondaryCont; titleColor: pal.colorOnSurface; subColor: pal.colorOnSurfVar; bodyFont: globalState.fontSecondary
    titleFont: globalState.fontPrimary; fontScale: globalState.fontScale

    ColumnLayout {
        Layout.fillWidth: true
        Layout.topMargin: 4; Layout.bottomMargin: 4
        spacing: 8
        WpTransPreview {
            id: wtgPreview
            active: wtg.expanded && settingsPopup.activeSection === "wallpaper"
        }
        Text {
            Layout.fillWidth: true
            text: tr(WpTrans.usesPos(wtg.type) ? "wpt_pos_hint" : (wtg.type === "none" ? "wpt_none_note" : (wtg.type === "simple" ? "wpt_simple_note" : (wtg.type === "random" || wtg.type === "any" ? "wpt_random_note" : "wpt_preview_hint"))))
            wrapMode: Text.WordWrap
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
            color: pal.muted
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8
        RowLayout {
            spacing: 10
            Text { text: "animation"; font.family: "Material Symbols Rounded"; font.pixelSize: 16; color: pal.primary }
            Text {
                text: tr("wpt_type")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                color: pal.colorOnSurfVar
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: WpTrans.types
                delegate: EChip {
                    required property string modelData
                    text: tr("wpt_t_" + modelData)
                    icon: WpTrans.icons[modelData]
                    filter: false
                    selected: wtg.type === modelData
                    onClicked: setWpTrans("wpTransType", modelData)
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: WpTrans.usesAngle(wtg.type)
        spacing: 16
        WpTransAngleDial {
            angle: globalState.wpTransAngle
            onPicked: (a, done) => setWpTrans("wpTransAngle", a, done)
        }
        WpTransSliderRow {
            icon: "rotate_right"
            label: tr("wpt_angle")
            valueText: Math.round(globalState.wpTransAngle) + "°"
            frac: globalState.wpTransAngle / 359
            onMoved: (f) => setWpTrans("wpTransAngle", Math.round(f * 359), false)
            onReleased: savePrefs()
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: WpTrans.usesWave(wtg.type)
        spacing: 10
        Repeater {
            model: [["wpt_wave_w", 0, "width"], ["wpt_wave_h", 1, "height"]]
            delegate: WpTransSliderRow {
                required property var modelData
                icon: modelData[2]
                label: tr(modelData[0])
                valueText: Math.round(globalState.wpTransWave[modelData[1]]) + " px"
                frac: (globalState.wpTransWave[modelData[1]] - 1) / 99
                onMoved: (f) => { var w = globalState.wpTransWave.slice(); w[modelData[1]] = Math.round(1 + f * 99); setWpTrans("wpTransWave", w, false); }
                onReleased: savePrefs()
            }
        }
    }

    WpTransSliderRow {
        visible: WpTrans.usesCurve(wtg.type)
        icon: "timer"
        label: tr("wpt_duration")
        valueText: globalState.wpTransDuration.toFixed(2) + " s"
        frac: (globalState.wpTransDuration - 0.2) / 4.8
        onMoved: (f) => setWpTrans("wpTransDuration", Math.round((0.2 + f * 4.8) * 20) / 20, false)
        onReleased: savePrefs()
    }

    WpTransCurveEditor {
        visible: WpTrans.usesCurve(wtg.type)
        timeFrac: wtgPreview.timeFrac
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: WpTrans.usesFps(wtg.type)
        spacing: 8
        RowLayout {
            spacing: 10
            Text { text: "speed"; font.family: "Material Symbols Rounded"; font.pixelSize: 16; color: pal.primary }
            Text {
                text: tr("wpt_fps")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                color: pal.colorOnSurfVar
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: [0, 30, 60, 75, 120, 144, 165, 240]
                delegate: EChip {
                    required property int modelData
                    text: modelData === 0 ? tr("wpt_fps_auto") : modelData + " fps"
                    selected: globalState.wpTransFps === modelData
                    onClicked: setWpTrans("wpTransFps", modelData)
                }
            }
        }
    }

    ESettingRow {
        visible: wtg.type !== "none"
        icon: "\ue40a"; label: tr("wpt_reveal_ui"); desc: tr("wpt_reveal_ui_d")
        ESwitch {
            checked: globalState.wpRevealUi
            onToggled: setWpTrans("wpRevealUi", !globalState.wpRevealUi)
        }
    }
}
