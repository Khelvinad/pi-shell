import QtQuick
import "../ui"
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

Rectangle {
    id: btPairPromptCard
    visible: globalState.btPromptType !== ""
    Layout.fillWidth: true
    radius: m3.cPanel(16)
    implicitHeight: btPromptCol.implicitHeight + 20
    color: globalState.alloyGlassEnabled ? ga(pal.alloyRaised, Math.max(0.9, globalState.alloyGlassOpacity)) : pal.alloyRaised
    border.width: 1
    border.color: ga(pal.primary, globalState.alloyOutlineStrength * 0.8)

    ColumnLayout {
        id: btPromptCol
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
            height: 34; radius: m3.cPanel(10)
            color: pal.surfaceDeep
            border.width: 1
            border.color: btPromptField.activeFocus ? pal.primary : "transparent"

            PwShapeRow {
                anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10; anchors.rightMargin: 10
                height: 26
                slot: 17; restSize: 15; activeSize: 21
                alignLeft: true
                visible: globalState.btPromptType === "pin"
                count: btPromptField.length
            }
            TextInput {
                id: btPromptField
                opacity: (globalState.btPromptType === "pin") ? 0 : 1
                Component.onCompleted: unifiedFrame.btPromptFieldRef = btPromptField
                Component.onDestruction: if (unifiedFrame.btPromptFieldRef === btPromptField) unifiedFrame.btPromptFieldRef = null
                anchors.fill: parent
                anchors.leftMargin: 10; anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale)
                color: pal.colorOnSurface
                echoMode: globalState.btPromptType === "pin" ? TextInput.Password : TextInput.Normal
                text: globalState.btPasswordDraft
                onTextChanged: globalState.btPasswordDraft = text
                Keys.onReturnPressed: btPromptConfirmBtn.doConfirm()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                height: 32; radius: m3.cPanel(10)
                color: pal.surfaceDeep
                Text { anchors.centerIn: parent; text: tr("bt_cancel"); font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); color: pal.colorOnSurface }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: globalState.btCancelPrompt() }
            }
            Rectangle {
                id: btPromptConfirmBtn
                function doConfirm() {
                    globalState.btSubmitPrompt(globalState.btPromptType === "confirm" ? "yes" : globalState.btPasswordDraft);
                }
                Layout.fillWidth: true
                height: 32; radius: m3.cPanel(10)
                color: pal.primary
                Text {
                    anchors.centerIn: parent
                    text: globalState.btPromptType === "confirm" ? tr("bt_yes") : tr("bt_send")
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                    color: pal.colorOnPrimary
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: btPromptConfirmBtn.doConfirm() }
            }
        }
    }
}
