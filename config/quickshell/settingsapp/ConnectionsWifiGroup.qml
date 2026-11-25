import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"
import "../settings"

SettingsGroup {
    property alias connWifiPromptField: connWifiPromptField
    Layout.fillWidth: true
    title: tr("wifi")
    icon: "\ue63e"
    titleSize: 12; bodySpacing: 10; innerBlock: false
    expanded: globalState.settingsExpanded["conn_wifi"] === true
    onToggled: globalState.toggleSettingsGroup("conn_wifi")
    accent: pal.primary; textColor: pal.colorOnSurfVar; lineColor: pal.surfaceVar; hoverColor: pal.surfaceVar
    cardColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.7) : pal.surfaceDeep; cardOpenColor: globalState.glassMode ? ga(pal.surfaceElevated, 0.78) : pal.surfaceElevated; innerColor: globalState.glassMode ? ga(pal.surfaceHigh, 0.82) : pal.surfaceHigh; iconContColor: pal.secondaryCont; titleColor: pal.colorOnSurface; subColor: pal.colorOnSurfVar; bodyFont: globalState.fontSecondary
    titleFont: globalState.fontPrimary; fontScale: globalState.fontScale

    headerTrailing: PressIconButton {
        Layout.preferredWidth: 28
        Layout.preferredHeight: 28
        cornerRadius: m3.cCtl(9)
        icon: "\ue5d5"
        iconSize: 18
        iconColor: pal.primary
        iconVisible: !(globalState.wifiScanning)
        hoverColor: pal.surfaceVar
        idleColor: "transparent"
        onClicked: globalState.wifiScanNetworks()
        MorphLoader {
            anchors.centerIn: parent
            size: 20
            fillColor: pal.primary
            visible: running
            running: globalState.wifiScanning
        }
    }

    ConnectionsWifiList { id: connWifiListColumn }

    Rectangle {
        visible: globalState.wifiPasswordSsid !== ""
        Layout.fillWidth: true
        radius: m3.corner(16)
        implicitHeight: connWifiPromptCol.implicitHeight + 20
        color: globalState.glassMode ? ga(containerDark(pal.primaryCont), 0.6) : containerDark(pal.primaryCont)

        ColumnLayout {
            id: connWifiPromptCol
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            Text {
                text: tr("wifi_enter_password") + " \"" + globalState.wifiPasswordSsid + "\""
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                color: pal.colorOnSurface
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Text {
                visible: globalState.wifiConnectError !== ""
                text: globalState.wifiConnectError
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
                color: pal.error
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.fillWidth: true
                height: 34; radius: m3.corner(10)
                color: pal.surfaceDeep
                border.width: 1
                border.color: connWifiPromptField.activeFocus ? pal.primary : "transparent"

                PwShapeRow {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 10; anchors.rightMargin: 36
                    height: 26
                    slot: 17; restSize: 15; activeSize: 21
                    alignLeft: true
                    visible: !globalState.wifiPasswordVisible
                    count: connWifiPromptField.length
                }
                TextInput {
                    id: connWifiPromptField
                    opacity: (!globalState.wifiPasswordVisible) ? 0 : 1
                    anchors.fill: parent
                    anchors.leftMargin: 10; anchors.rightMargin: 36
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale)
                    color: pal.colorOnSurface
                    echoMode: globalState.wifiPasswordVisible ? TextInput.Normal : TextInput.Password
                    text: globalState.wifiPasswordDraft
                    onTextChanged: globalState.wifiPasswordDraft = text
                    Keys.onReturnPressed: connWifiPromptConfirmBtn.doConfirm()
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.rightMargin: 4
                    width: 26; height: 26; radius: m3.cCtl(m3Ib29Ma.pressed ? Math.max(4, (8) * 0.5) : (8)); Behavior on radius { M3SpringAnim { token: "spatialFast" } }
                    color: connWifiEyeHov.hovered ? pal.primaryCont : "transparent"
                    Behavior on color { M3ColorAnim { ms: m3.durFast } }
                    FadeIcon {
                        anchors.centerIn: parent
                        text: globalState.wifiPasswordVisible ? "\ue8f4" : "\ue8f5"
                        font.family: "Material Symbols Rounded"; font.pixelSize: 15
                        color: pal.muted
                    }
                    HoverHandler { id: connWifiEyeHov }
                    MouseArea { id: m3Ib29Ma;
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: globalState.wifiPasswordVisible = !globalState.wifiPasswordVisible
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    height: 32; radius: m3.corner(10)
                    color: pal.surfaceDeep
                    Text { anchors.centerIn: parent; text: tr("bt_cancel"); font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); color: pal.colorOnSurface }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: globalState.wifiCancelPassword() }
                }
                Rectangle {
                    id: connWifiPromptConfirmBtn
                    function doConfirm() { globalState.wifiSubmitPassword(); }
                    Layout.fillWidth: true
                    height: 32; radius: m3.corner(10)
                    color: pal.primary
                    Text {
                        anchors.centerIn: parent
                        text: tr("bt_send")
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                        color: pal.colorOnPrimary
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: connWifiPromptConfirmBtn.doConfirm() }
                }
            }
        }
    }
}
