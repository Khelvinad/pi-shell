import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

ESection {
    title: tr("inf_group_magnet")
    subtitle: tr("magnet_note")
    icon: ""

    Repeater {
        model: [
        { prop: "magnetEnabled", label: "magnet_enabled", icon: "", master: true  },
        { prop: "magnetMove",    label: "magnet_move",    icon: "", master: false },
        { prop: "magnetResize",  label: "magnet_resize",  icon: "", master: false },
        { prop: "magnetResnap",  label: "magnet_resnap",  icon: "", master: false },
        { prop: "magnetAlign",   label: "magnet_align",   icon: "", master: false },
        { prop: "magnetNoAnim",  label: "magnet_noanim",  icon: "", master: false }
        ]
        delegate: ESettingRow {
            id: mgToggleRow
            required property var modelData
            readonly property bool on: globalState[modelData.prop] === true
            readonly property bool usable: modelData.master || globalState.magnetEnabled
            icon: modelData.icon; label: tr(modelData.label)
            opacity: usable ? 1 : 0.45
            Behavior on opacity { M3NumberAnim {} }
            ESwitch {
                checked: mgToggleRow.on
                enabled: mgToggleRow.usable
                onToggled: setMagnetBool(mgToggleRow.modelData.prop, !mgToggleRow.on)
            }
        }
    }

    Repeater {
        model: [
        { prop: "magnetGap",       label: "magnet_gap",        icon: "" },
        { prop: "magnetSnapDist",  label: "magnet_snap",       icon: "" },
        { prop: "magnetBreakAway", label: "magnet_break_away", icon: "" },
        { prop: "magnetBreakInto", label: "magnet_break_into", icon: "" }
        ]
        delegate: ESettingRow {
            id: mgSliderRow
            required property var modelData
            readonly property real val: globalState[modelData.prop]
            readonly property real vmin: magnetLimits[modelData.prop][0]
            readonly property real span: magnetLimits[modelData.prop][1] - vmin
            icon: modelData.icon; label: tr(modelData.label); desc: Math.round(val) + " px"
            opacity: globalState.magnetEnabled ? 1 : 0.45
            Behavior on opacity { M3NumberAnim {} }
            FractionSlider {
                Layout.preferredWidth: 280
                value: (mgSliderRow.val - mgSliderRow.vmin) / mgSliderRow.span
                trackH: 14
                handleHOverride: 20
                height: 22
                activeColor: pal.toggleOn
                inactiveColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
                showBubble: false
                enabled: globalState.magnetEnabled
                onFracMoved: (frac) => setMagnetValue(mgSliderRow.modelData.prop, mgSliderRow.vmin + frac * mgSliderRow.span)
                onFracReleased: { savePrefs(); syncMagnetFile(); }
            }
        }
    }
}
