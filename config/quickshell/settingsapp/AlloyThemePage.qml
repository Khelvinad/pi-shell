import QtQuick
import QtQuick.Layouts
import "../ui"

Item {
    anchors.fill: parent
    EPage {
        anchors.fill: parent
        anchors.leftMargin: 24; anchors.rightMargin: 12
        ESection {
            title: "Alloy theme studio"
            subtitle: "Live wallpaper-derived roles. Existing fonts and protected layouts are unchanged."
            RowLayout {
                Layout.fillWidth: true
                Repeater {
                    model: [pal.alloySurface, pal.alloyRaised, pal.alloyHigh, pal.alloyOutline, pal.primary]
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; Layout.preferredHeight: 44
                        color: modelData; radius: 4
                        border.width: 1; border.color: pal.alloyOutline
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 94
                radius: m3.cPanel(12)
                color: globalState.glassMode ? ga(pal.alloySurface, 0.87) : pal.alloySurface
                border.width: 1; border.color: pal.alloyOutline
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 12
                    Text { text: "Industrial control preview"; font.family: globalState.fontPrimary; color: pal.alloyText }
                    AlloyMeter { Layout.fillWidth: true; Layout.preferredHeight: 22; fraction: 0.68; activeColor: pal.primary; inactiveColor: pal.alloyHigh }
                }
            }
            ESettingRow {
                label: "Glass mode"
                ESwitch { checked: globalState.glassMode; onToggled: setGlassMode(!globalState.glassMode) }
            }
            Flow {
                Layout.fillWidth: true; spacing: 8
                EButton { text: "Colors and opacity"; onClicked: settingsWindow.setSection("color") }
                EButton { text: "Geometry"; onClicked: settingsWindow.setSection("shapes") }
                EButton { text: "Motion"; onClicked: settingsWindow.setSection("motion") }
                EButton { text: "Wallpaper profiles"; onClicked: settingsWindow.setSection("wallpaper") }
            }
        }
    }
}
