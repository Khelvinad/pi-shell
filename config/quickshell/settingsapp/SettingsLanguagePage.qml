import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

Item {
    id: sdLanguagePage
    anchors.fill: parent
    visible: settingsPopup.activeSection === "language"
    EPage {
        anchors.fill: parent
        anchors.leftMargin: 24; anchors.rightMargin: 12; anchors.bottomMargin: 16

        ESection {
            title: tr("sd_lang_region")
            subtitle: tr("sd_lang_d")
            icon: "\ue8e2"
            SegmentedPill {
                Layout.fillWidth: true
                columns: 5
                segHeight: 28
                fontSize: Math.round(11 * globalState.fontScale)
                options: i18n.languages.map(function(l) { return { value: l.code, label: l.name }; })
                current: globalState.language
                onPicked: (v) => setLanguage(v)
                trackColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
                selectedColor: pal.primary
                textColor: pal.colorOnSurfVar
                selectedTextColor: pal.colorOnPrimary
                iconColor: pal.primary
            }
            ESettingRow {
                icon: "\ue8b5"; label: tr("clock_format")
                SegmentedPill {
                    Layout.preferredWidth: 120
                    segHeight: 28
                    options: [{ value: false, label: "12h" }, { value: true, label: "24h" }]
                    current: globalState.clockFormat24h
                    onPicked: (v) => setClockFormat24h(v)
                    trackColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
                    selectedColor: pal.primary
                    textColor: pal.colorOnSurfVar
                    selectedTextColor: pal.colorOnPrimary
                    iconColor: pal.primary
                }
            }
        }

        WeatherLocSection {}

        HolidaySection {}
    }
}
