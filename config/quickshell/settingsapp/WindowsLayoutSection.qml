import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

ESection {
    title: tr("inf_group_layout")
    subtitle: tr("sd_win_layout_d")
    icon: ""

    ESettingRow {
        icon: ""; label: tr("tiling_layout")
        SegmentedPill {
            Layout.preferredWidth: 240
            segHeight: 28
            fontSize: Math.round(11 * globalState.fontScale)
            options: [{ value: "dwindle", label: tr("layout_dwindle") }, { value: "master", label: tr("layout_master") }]
            current: globalState.layoutMode
            onPicked: (v) => setLayoutMode(v)
            trackColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
            selectedColor: pal.primary
            textColor: pal.colorOnSurfVar
            selectedTextColor: pal.colorOnPrimary
            iconColor: pal.primary
        }
    }
    ESettingRow {
        icon: ""; label: tr("all_floating")
        ESwitch {
            checked: globalState.allFloating
            onToggled: setAllFloating(!globalState.allFloating)
        }
    }
}
