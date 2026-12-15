import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../ui"

Item {
    id: studio
    anchors.fill: parent
    property string statusMessage: ""
    function themeData() {
        return {version: 1, glass: globalState.alloyGlassEnabled, opacity: globalState.alloyGlassOpacity,
                outlines: globalState.alloyWidgetOutlines, outlineStrength: globalState.alloyOutlineStrength};
    }
    function importTheme() {
        try {
            var d = JSON.parse(exchange.text);
            if (!d || d.version !== 1 || typeof d.glass !== "boolean" ||
                typeof d.outlines !== "boolean" || typeof d.opacity !== "number" || !isFinite(d.opacity) ||
                typeof d.outlineStrength !== "number" || !isFinite(d.outlineStrength)) throw Error("invalid theme");
            globalState.alloyGlassEnabled = d.glass;
            globalState.alloyWidgetOutlines = d.outlines;
            globalState.alloyGlassOpacity = Math.max(0.55, Math.min(1, d.opacity));
            globalState.alloyOutlineStrength = Math.max(0.15, Math.min(1, d.outlineStrength));
            savePrefs();
            statusMessage = "Alloy appearance imported.";
        } catch (e) { statusMessage = "Invalid Alloy appearance JSON. Nothing changed."; }
    }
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
                color: globalState.alloyGlassEnabled ? ga(pal.alloySurface, globalState.alloyGlassOpacity) : pal.alloySurface
                border.width: 1; border.color: ga(pal.alloyOutline, globalState.alloyOutlineStrength)
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 12
                    Text { text: "Industrial control preview"; font.family: globalState.fontPrimary; color: pal.alloyText }
                    AlloyMeter { Layout.fillWidth: true; Layout.preferredHeight: 22; fraction: 0.68; activeColor: pal.primary; inactiveColor: pal.alloyHigh }
                }
            }
            ESettingRow {
                label: "Alloy smoked glass"
                ESwitch { checked: globalState.alloyGlassEnabled; onToggled: { globalState.alloyGlassEnabled = !globalState.alloyGlassEnabled; savePrefs(); } }
            }
            ESettingRow {
                label: "Surface opacity"; desc: Math.round(globalState.alloyGlassOpacity * 100) + "%"
                FractionSlider {
                    Layout.preferredWidth: 180
                    value: (globalState.alloyGlassOpacity - 0.55) / 0.45
                    onFracMoved: (f) => globalState.alloyGlassOpacity = 0.55 + f * 0.45
                    onFracReleased: savePrefs()
                }
            }
            ESettingRow {
                label: "Outline strength"; desc: Math.round(globalState.alloyOutlineStrength * 100) + "%"
                FractionSlider {
                    Layout.preferredWidth: 180
                    value: (globalState.alloyOutlineStrength - 0.15) / 0.85
                    onFracMoved: (f) => globalState.alloyOutlineStrength = 0.15 + f * 0.85
                    onFracReleased: savePrefs()
                }
            }
            ESettingRow {
                label: "Outlined desktop widgets"
                ESwitch { checked: globalState.alloyWidgetOutlines; onToggled: { globalState.alloyWidgetOutlines = !globalState.alloyWidgetOutlines; savePrefs(); } }
            }
            Flow {
                Layout.fillWidth: true; spacing: 8
                EButton { text: "Colors and opacity"; onClicked: settingsWindow.setSection("color") }
                EButton { text: "Geometry"; onClicked: settingsWindow.setSection("shapes") }
                EButton { text: "Motion"; onClicked: settingsWindow.setSection("motion") }
                EButton { text: "Wallpaper profiles"; onClicked: settingsWindow.setSection("wallpaper") }
            }
        }
        ESection {
            title: "Share appearance"
            subtitle: "Copy or paste this JSON. Only Alloy surface preferences are included; wallpapers, fonts, layout and authentication are untouched."
            TextArea {
                id: exchange
                Layout.fillWidth: true; Layout.preferredHeight: 145
                wrapMode: TextEdit.Wrap
                placeholderText: "Alloy appearance JSON"
            }
            Flow {
                Layout.fillWidth: true; spacing: 8
                EButton { text: "Export"; onClicked: { exchange.text = JSON.stringify(studio.themeData(), null, 2); exchange.selectAll(); studio.statusMessage = "Appearance JSON ready to copy."; } }
                EButton { text: "Apply pasted JSON"; onClicked: studio.importTheme() }
            }
            EText { text: studio.statusMessage; visible: text !== ""; Layout.fillWidth: true; wrapMode: Text.WordWrap }
        }
    }
}
