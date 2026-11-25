import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Settings > Region: calendar country holidays; only the weather location's country is ever used
ESection {
    id: hs
    title: tr("hol_title")
    subtitle: tr("hol_d")
    icon: ""

    ESettingRow {
        icon: "flag"; label: tr("hol_show"); desc: tr("hol_show_d")
        ESwitch {
            checked: globalState.calHolidays
            onToggled: { globalState.calHolidays = !globalState.calHolidays; savePrefs(); globalState.playUiClick(); }
        }
    }
    ESettingRow {
        enabled: globalState.calHolidays
        opacity: enabled ? 1 : 0.4
        icon: "local_florist"; label: tr("hol_obs"); desc: tr("hol_obs_d")
        ESwitch {
            checked: globalState.calObservances
            onToggled: { globalState.calObservances = !globalState.calObservances; savePrefs(); globalState.playUiClick(); }
        }
    }
    RowLayout {
        visible: globalState.calHolidays
        Layout.fillWidth: true
        spacing: 12
        ELoading { visible: globalState.holidayStatus === "loading"; size: 28; running: visible }
        EIcon {
            visible: globalState.holidayStatus !== "loading"
            name: globalState.holidayStatus === "ok" ? "flag" : "error"
            color: globalState.holidayStatus === "ok" ? m3.tertiary : m3.error
        }
        EText {
            Layout.fillWidth: true
            role: "bodyMedium"
            wrapMode: Text.WordWrap
            color: globalState.holidayStatus === "ok" || globalState.holidayStatus === "loading" ? m3.inkSurface : m3.error
            text: globalState.holidayStatus === "ok"
                ? tr("hol_status").arg(globalState.holidayCountry + (globalState.holidayQueryCc === "auto" ? " (" + tr("cx_hol_by_ip") + ")" : ""))
                                  .arg(Object.keys(globalState.holidayMap).length)
                : tr("cx_hol_state_" + (globalState.holidayStatus === "" ? "loading" : globalState.holidayStatus)).replace("%1", globalState.holidayCountry)
        }
        EButton { size: "xs"; variant: "tonal"; text: tr("hol_refresh"); enabled: globalState.holidayStatus !== "loading"; onClicked: refreshHolidays(true) }
    }
    EText {
        Layout.fillWidth: true
        role: "bodySmall"; color: m3.inkSurfaceVariant; opacity: 0.8
        text: tr("hol_source")
    }
}
