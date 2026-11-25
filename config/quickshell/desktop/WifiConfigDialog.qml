import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Wi-Fi module settings docked on the right in edit mode (⚙ on the module): activity arrows, live Mbps
Rectangle {
    id: wcd
    readonly property bool open: globalState.wifiConfigOpen && globalState.desktopEditMode
    readonly property real dockW: 340
    width: dockW
    x: parent.width - editBarEdges.sRight - 12 - width + (open ? 0 : width + 24)
    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
    y: editBarEdges.sTop + 12
    height: Math.min(wcdCol.implicitHeight + 32, parent.height - editBarEdges.sTop - editBarEdges.sBottom - 24)
    opacity: open ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 160 } }
    visible: opacity > 0.01
    z: 40
    radius: m3.cWidget(24)
    color: desktopEditorMainMenu.color
    border.width: 1
    border.color: ga(desktopEditorMainMenu.cOn, 0.35)
    MouseArea { anchors.fill: parent }

    ColumnLayout {
        id: wcdCol
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.margins: 16
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Rectangle {
                Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 18
                color: desktopEditorMainMenu.cOn
                Text { anchors.centerIn: parent; text: globalState.wifiIcon; font.family: "Material Symbols Rounded"; font.pixelSize: 20; color: desktopEditorMainMenu.cOnTxt }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text { text: tr("wifi_module_settings"); font.family: globalState.fontPrimary; font.pixelSize: Math.round(16 * globalState.fontScale); font.weight: Font.Bold; color: desktopEditorMainMenu.cText }
                Text { text: tr("wifi_module_sub"); font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); color: desktopEditorMainMenu.cOn }
            }
            PressIconButton {
                size: 34; cornerRadius: m3.cCtl(17); icon: ""; iconSize: 19
                iconColor: desktopEditorMainMenu.cSub; idleColor: "transparent"; hoverColor: ga(desktopEditorMainMenu.cOn, 0.18)
                onClicked: globalState.wifiConfigOpen = false
            }
        }

        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: tr("wifi_module_hint")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
            color: desktopEditorMainMenu.cMuted
        }

        WifiOptionRow {
            icon: ""
            label: tr("wifi_show_arrows"); desc: tr("wifi_show_arrows_d")
            checked: globalState.wifiShowArrows
            onToggled: { globalState.wifiShowArrows = !globalState.wifiShowArrows; savePrefs(); }
        }
        WifiOptionRow {
            icon: ""
            label: tr("wifi_show_speed"); desc: tr("wifi_show_speed_d")
            checked: globalState.wifiShowSpeed
            onToggled: { globalState.wifiShowSpeed = !globalState.wifiShowSpeed; savePrefs(); }
        }
    }
}
