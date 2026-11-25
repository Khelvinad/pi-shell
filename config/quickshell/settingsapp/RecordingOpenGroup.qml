import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"
import "../settings"
import "../panels"

SettingsGroup {
    Layout.fillWidth: true
    title: tr("rec_group_output")
    icon: "\ue2c7"
    titleSize: 12; bodySpacing: 12
    expanded: globalState.settingsExpanded["rec_group_output"] === true
    onToggled: globalState.toggleSettingsGroup("rec_group_output")
    accent: pal.primary; textColor: pal.colorOnSurfVar; lineColor: pal.surfaceVar; hoverColor: pal.surfaceVar
cardColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.7) : pal.surfaceDeep; cardOpenColor: globalState.glassMode ? ga(pal.surfaceElevated, 0.78) : pal.surfaceElevated; innerColor: globalState.glassMode ? ga(pal.surfaceHigh, 0.82) : pal.surfaceHigh; iconContColor: pal.secondaryCont; titleColor: pal.colorOnSurface; subColor: pal.colorOnSurfVar; bodyFont: globalState.fontSecondary
    titleFont: globalState.fontPrimary; fontScale: globalState.fontScale

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            FadeIcon { text: globalState.recMic ? "\ue029" : "\ue02b"; font.family: "Material Symbols Rounded"; font.pixelSize: 16; color: pal.primary }
            Text {
                Layout.fillWidth: true
                text: tr("rec_mic")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                color: pal.colorOnSurfVar
            }
            ESwitch {
                checked: globalState.recMic
                onToggled: setRecMic(!globalState.recMic)
            }
        }
        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: tr("rec_mic_note") + " " + tr("rec_apply_note")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
            color: pal.mutedDeep
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Text { text: "\ue2c7"; font.family: "Material Symbols Rounded"; font.pixelSize: 16; color: pal.primary }
        Text {
            Layout.fillWidth: true
            text: tr("rec_folder")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: pal.colorOnSurfVar
            elide: Text.ElideRight; Marquee {}
        }
        Rectangle {
            Layout.preferredWidth: recOpenTxt.implicitWidth + 24
            height: 30; radius: m3.corner(10)
            color: recOpenHov.hovered ? pal.surfaceVar : (globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep)
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
            Text {
                id: recOpenTxt
                anchors.centerIn: parent
                text: tr("rec_open_folder")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                color: pal.colorOnSurface
            }
            HoverHandler { id: recOpenHov }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: openRecFolder() }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: globalState.recBackendAvail === "wf"
        wrapMode: Text.WordWrap
        text: tr("rec_wf_note")
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
        color: pal.mutedDeep
    }
}
