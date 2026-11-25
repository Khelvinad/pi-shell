import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"
import "../settings"

SettingsGroup {
    property alias connBtColors: connBtColors
    property alias connBtDeviceDelegateComponent: connBtDeviceDelegateComponent
    property alias connBtPromptField: connBtPromptField
    Layout.fillWidth: true
    title: tr("bluetooth")
    icon: "\ue1a7"
    titleSize: 12; bodySpacing: 10; innerBlock: false
    expanded: globalState.settingsExpanded["conn_bt"] === true
    onToggled: globalState.toggleSettingsGroup("conn_bt")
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
        iconVisible: !(globalState.btScanning)
        hoverColor: pal.surfaceVar
        idleColor: "transparent"
        onClicked: {
            btPairedModel.clear();
            btAvailableModel.clear();
            networkBackend.btCtlProcRef.write("devices Paired\n");
            networkBackend.btCtlProcRef.write("devices Connected\n");
        }
        MorphLoader {
            anchors.centerIn: parent
            size: 20
            fillColor: pal.primary
            visible: running
            running: globalState.btScanning
        }
    }

    ConnectionsBtStatusCard { id: connectionsBtStatusCard }

    QtObject {
        id: connBtColors
        property color primary:        pal.primary
        property color colorOnPrimary: pal.colorOnPrimary
        property color colorOnSurface: pal.colorOnSurface
        property color muted:          pal.muted
        property color surfaceDeep:    pal.surfaceDeep
        property color errorDark:      Qt.darker(pal.error, 1.6)
        property color cardBg:         pal.surfaceHigh
    }

    Component {
        id: connBtDeviceDelegateComponent
        ConnectionsBtDeviceRow { id: connectionsBtDeviceRow }
    }

    ConnectionsBtSavedDevices { id: connectionsBtSavedDevices }

    Rectangle {
        visible: globalState.btPromptType !== ""
        Layout.fillWidth: true
        radius: m3.corner(16)
        implicitHeight: connBtPromptCol.implicitHeight + 20
        color: globalState.glassMode ? ga(containerDark(pal.primaryCont), 0.6) : containerDark(pal.primaryCont)

        ColumnLayout {
            id: connBtPromptCol
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            Text {
                text: globalState.btPromptType === "confirm"
                ? (tr("bt_confirm_code") + ": " + globalState.btPromptText)
                : tr("bt_enter_code")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                color: pal.colorOnSurface
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Rectangle {
                visible: globalState.btPromptType !== "confirm"
                Layout.fillWidth: true
                height: 34; radius: m3.corner(10)
                color: pal.surfaceDeep
                border.width: 1
                border.color: connBtPromptField.activeFocus ? pal.primary : "transparent"

                PwShapeRow {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 10; anchors.rightMargin: 10
                    height: 26
                    slot: 17; restSize: 15; activeSize: 21
                    alignLeft: true
                    visible: globalState.btPromptType === "pin"
                    count: connBtPromptField.length
                }
                TextInput {
                    id: connBtPromptField
                    opacity: (globalState.btPromptType === "pin") ? 0 : 1
                    anchors.fill: parent
                    anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale)
                    color: pal.colorOnSurface
                    echoMode: globalState.btPromptType === "pin" ? TextInput.Password : TextInput.Normal
                    text: globalState.btPasswordDraft
                    onTextChanged: globalState.btPasswordDraft = text
                    Keys.onReturnPressed: connBtPromptConfirmBtn.doConfirm()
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
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: globalState.btCancelPrompt() }
                }
                Rectangle {
                    id: connBtPromptConfirmBtn
                    function doConfirm() {
                        globalState.btSubmitPrompt(globalState.btPromptType === "confirm" ? "yes" : globalState.btPasswordDraft);
                    }
                    Layout.fillWidth: true
                    height: 32; radius: m3.corner(10)
                    color: pal.primary
                    Text {
                        anchors.centerIn: parent
                        text: globalState.btPromptType === "confirm" ? tr("bt_yes") : tr("bt_send")
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                        color: pal.colorOnPrimary
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: connBtPromptConfirmBtn.doConfirm() }
                }
            }
        }
    }
}
