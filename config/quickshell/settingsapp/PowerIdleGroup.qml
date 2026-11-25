import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"
import "../settings"

// Settings > Power: action to run after the session goes idle, and what holds it back
SettingsGroup {
    id: idleGroup
    Layout.fillWidth: true
    title: tr("power_group_idle")
    icon: "bedtime"
    titleSize: 12; bodySpacing: 14
    expanded: globalState.settingsExpanded["power_group_idle"] !== false
    onToggled: { var m = Object.assign({}, globalState.settingsExpanded); m["power_group_idle"] = (m["power_group_idle"] === false); globalState.settingsExpanded = m; }
    accent: pal.primary; textColor: pal.colorOnSurfVar; lineColor: pal.surfaceVar; hoverColor: pal.surfaceVar
    cardColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.7) : pal.surfaceDeep; cardOpenColor: globalState.glassMode ? ga(pal.surfaceElevated, 0.78) : pal.surfaceElevated; innerColor: globalState.glassMode ? ga(pal.surfaceHigh, 0.82) : pal.surfaceHigh; iconContColor: pal.secondaryCont; titleColor: pal.colorOnSurface; subColor: pal.colorOnSurfVar; bodyFont: globalState.fontSecondary
    titleFont: globalState.fontPrimary; fontScale: globalState.fontScale

    readonly property bool on: globalState.idleTimeout > 0
    function setIdle(key, v) { globalState[key] = v; savePrefs(); }
    function timeLabel(s) { return s === 0 ? tr("idle_never") : s < 60 ? s + " s" : s < 3600 ? (s / 60) + " min" : (s / 3600) + " h"; }

    SystemOptionRow {
        icon: "timer"; label: tr("idle_timeout"); valueText: idleGroup.timeLabel(globalState.idleTimeout)
        SegmentedPill {
            Layout.fillWidth: true
            columns: 4
            options: [15, 30, 60, 300, 600, 1800, 3600, 0].map(function (n) { return { value: n, label: idleGroup.timeLabel(n) }; })
            current: globalState.idleTimeout
            onPicked: (v) => idleGroup.setIdle("idleTimeout", v)
            selectedColor: pal.primary; textColor: pal.colorOnSurfVar; selectedTextColor: pal.colorOnPrimary; iconColor: pal.primary
        }
    }

    SystemOptionRow {
        enabled: idleGroup.on; opacity: enabled ? 1 : 0.45
        icon: "bolt"; label: tr("idle_action"); hint: globalState.idleAction === "shutdown" && globalState.powerConfirmEnabled ? tr("idle_action_shutdown_d") : ""
        SegmentedPill {
            Layout.fillWidth: true
            options: [{ value: "lock", label: tr("idle_act_lock"), icon: "lock" },
                      { value: "sleep", label: tr("idle_act_sleep"), icon: "bedtime" },
                      { value: "shutdown", label: tr("idle_act_shutdown"), icon: "power_settings_new" }]
            current: globalState.idleAction
            onPicked: (v) => idleGroup.setIdle("idleAction", v)
            selectedColor: pal.primary; textColor: pal.colorOnSurfVar; selectedTextColor: pal.colorOnPrimary; iconColor: pal.primary
        }
    }

    PowerSwitchRow {
        enabled: idleGroup.on; opacity: enabled ? 1 : 0.45
        icon: "fullscreen"; title: tr("idle_fullscreen"); hint: tr("idle_fullscreen_d")
        checked: globalState.idleFullscreenBlock
        onToggled: idleGroup.setIdle("idleFullscreenBlock", !globalState.idleFullscreenBlock)
    }

    SystemOptionRow {
        enabled: idleGroup.on; opacity: enabled ? 1 : 0.45
        icon: "picture_in_picture"; label: tr("idle_windowed"); hint: tr("idle_windowed_d_" + globalState.idleWindowedMedia)
        SegmentedPill {
            Layout.fillWidth: true
            options: [{ value: "block", label: tr("idle_win_block") }, { value: "lock", label: tr("idle_win_lock") }, { value: "ignore", label: tr("idle_win_ignore") }]
            current: globalState.idleWindowedMedia
            onPicked: (v) => idleGroup.setIdle("idleWindowedMedia", v)
            selectedColor: pal.primary; textColor: pal.colorOnSurfVar; selectedTextColor: pal.colorOnPrimary; iconColor: pal.primary
        }
    }

    PowerSwitchRow {
        enabled: idleGroup.on; opacity: enabled ? 1 : 0.45
        icon: "sports_esports"; title: tr("idle_gamepad"); hint: tr("idle_gamepad_d")
        checked: globalState.idleGamepad
        onToggled: idleGroup.setIdle("idleGamepad", !globalState.idleGamepad)
    }

    PowerSwitchRow {
        enabled: idleGroup.on; opacity: enabled ? 1 : 0.45
        icon: "front_hand"; title: tr("idle_inhibitors"); hint: tr("idle_inhibitors_d")
        checked: globalState.idleRespectInhibitors
        onToggled: idleGroup.setIdle("idleRespectInhibitors", !globalState.idleRespectInhibitors)
    }

    PowerIdleCheck { enabled: idleGroup.on; opacity: enabled ? 1 : 0.45 }
}
