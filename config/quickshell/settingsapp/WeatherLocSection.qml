import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Settings > Region: where the weather comes from (IP estimate or a picked place)
ESection {
    id: wls
    title: tr("wloc_title")
    subtitle: tr("wloc_d")
    icon: ""
    readonly property bool manual: globalState.weatherLocMode === "manual"

    WeatherLocLogic { id: wlLogic }
    Component.onCompleted: if (manual) wlLogic.ensure()
    onManualChanged: if (manual) wlLogic.ensure()

    function setMode(m) {
        if (globalState.weatherLocMode === m) return;
        globalState.weatherLocMode = m;
        savePrefs();
        globalState.playUiClick();
    }

    SegmentedPill {
        Layout.fillWidth: true
        segHeight: 40
        options: [{ value: "auto", label: tr("wloc_auto"), icon: "" }, { value: "manual", label: tr("wloc_manual"), icon: "" }]
        current: globalState.weatherLocMode
        onPicked: (v) => wls.setMode(v)
        trackColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
        selectedColor: pal.primary
        textColor: pal.colorOnSurfVar
        selectedTextColor: pal.colorOnPrimary
        iconColor: pal.primary
    }

    ESettingRow {
        visible: !wls.manual
        icon: ""
        label: globalState.weatherCity !== "" ? tr("wloc_detected").arg(globalState.weatherCity) : tr("wloc_auto")
        desc: tr("wloc_auto_note")
    }

    EListItem {
        visible: wls.manual
        Layout.fillWidth: true
        first: true; last: true
        selected: globalState.weatherLocManual
        icon: globalState.weatherLocManual ? "check" : "location_off"
        title: globalState.weatherLocManual ? globalState.weatherLoc.name : tr("wloc_none")
        subtitle: globalState.weatherLocManual ? (globalState.weatherLoc.sub || tr("wloc_current")) : tr("wloc_none_d")
    }

    ColumnLayout {
        visible: wls.manual
        Layout.fillWidth: true
        spacing: 12

        RowLayout {
            visible: wlLogic.error !== ""
            Layout.fillWidth: true
            spacing: 12
            EIcon { name: "error"; color: m3.error }
            EText { Layout.fillWidth: true; role: "bodyMedium"; color: m3.error; wrapMode: Text.WordWrap; text: wlLogic.error }
            EButton { size: "xs"; variant: "tonal"; text: tr("wloc_retry"); onClicked: wlLogic.ready ? wlLogic.open(wlLogic.path) : wlLogic.ensure() }
        }

        RowLayout {
            visible: !wlLogic.ready && wlLogic.error === ""
            Layout.fillWidth: true
            spacing: 12
            ELoading { size: 32; running: visible }
            EText { Layout.fillWidth: true; role: "bodyMedium"; color: m3.inkSurfaceVariant; wrapMode: Text.WordWrap; text: tr("wloc_building") }
        }

        WeatherLocSearchField { id: wlSearch; visible: wlLogic.ready; logic: wlLogic }

        WeatherLocList {
            visible: wlLogic.ready && wlSearch.text.trim().length >= 2
            logic: wlLogic
            model: wlLogic.results
            loading: wlLogic.searching
            emptyText: tr("wloc_no_results")
            onPicked: (it) => wlLogic.pick(it)
        }

        WeatherLocBrowser {
            visible: wlLogic.ready && wlSearch.text.trim().length < 2
            logic: wlLogic
        }

        EText {
            Layout.fillWidth: true
            role: "bodySmall"; color: m3.inkSurfaceVariant; opacity: 0.8
            text: tr("wloc_source")
        }
    }
}
