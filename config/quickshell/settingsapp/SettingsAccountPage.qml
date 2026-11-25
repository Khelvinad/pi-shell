import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Settings: account (profile photo shown on the lock and login screens)
Item {
    id: sdAccountPage
    anchors.fill: parent
    visible: settingsPopup.activeSection === "account"
    EPage {
        anchors.fill: parent
        anchors.leftMargin: 24; anchors.rightMargin: 12; anchors.bottomMargin: 16

        ESection {
            title: tr("acc_profile")
            subtitle: tr("acc_profile_d")
            icon: ""

            RowLayout {
                Layout.fillWidth: true
                spacing: 28

                Item {
                    id: accAvatarBox
                    Layout.preferredWidth: 148; Layout.preferredHeight: 148
                    readonly property bool hot: accAvatarHov.hovered || accDrop.containsDrag
                    UserAvatar {
                        id: accAvatar
                        anchors.centerIn: parent
                        width: 140; height: 140
                        scale: accAvatarBox.hot ? 1.04 : 1
                        Behavior on scale { M3SpringAnim { token: "spatialFast"; epsilon: 0.002 } }
                    }
                    MShape {
                        anchors.fill: accAvatar
                        from: m3.accentShape; to: m3.accentShape; t: 1; inset: 1
                        fill: "#73000000"
                        opacity: accAvatarBox.hot || avatarServices.busy ? 1 : 0
                        Behavior on opacity { M3NumberAnim {} }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !avatarServices.busy
                        opacity: accAvatarBox.hot ? 1 : 0
                        Behavior on opacity { M3NumberAnim {} }
                        text: ""
                        font.family: "Material Symbols Rounded"; font.pixelSize: 36
                        color: "white"
                    }
                    ELoading {
                        anchors.centerIn: parent
                        size: 36
                        visible: avatarServices.busy
                        running: avatarServices.busy
                        color: "white"
                    }
                    HoverHandler { id: accAvatarHov; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: avatarServices.pick() }
                    DropArea {
                        id: accDrop
                        anchors.fill: parent
                        onEntered: (drag) => { if (!drag.hasUrls) drag.accepted = false; }
                        onDropped: (drop) => { if (drop.hasUrls) avatarServices.setFrom(drop.urls[0]); }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    EText { role: "headlineMedium"; emph: true; text: globalState.userDisplayName; Layout.fillWidth: true; elide: Text.ElideRight }
                    EText {
                        role: "bodyLarge"; color: m3.inkSurfaceVariant
                        text: "@" + globalState.lockUsername
                        visible: globalState.lockUsername !== "" && globalState.lockUsername !== globalState.userDisplayName
                        Layout.fillWidth: true; elide: Text.ElideRight
                    }
                    Flow {
                        Layout.fillWidth: true
                        Layout.topMargin: 12
                        spacing: 10
                        EButton {
                            size: "s"; icon: ""
                            text: accAvatar.hasImage ? tr("acc_change_photo") : tr("acc_add_photo")
                            busy: avatarServices.busy
                            onClicked: avatarServices.pick()
                        }
                        EButton {
                            size: "s"; variant: "tonal"; icon: ""
                            text: tr("acc_remove_photo")
                            visible: accAvatar.hasImage
                            enabled: !avatarServices.busy
                            onClicked: avatarServices.clear()
                        }
                    }
                    EText {
                        Layout.fillWidth: true; Layout.topMargin: 4
                        role: "bodySmall"
                        color: avatarServices.lastError !== "" ? m3.error : m3.inkSurfaceVariant
                        text: avatarServices.lastError !== "" ? avatarServices.lastError : tr("acc_drop_hint")
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }

        AccountPasswordSection {}

        AccountUsersSection {}
    }
}
