import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// One account in Settings > Account > Users: badges, admin toggle, delete with inline confirm
Rectangle {
    id: aur
    property var user: ({})
    property bool first: false
    property bool last: false
    property bool confirming: false
    readonly property bool busy: accountServices.busyUser === user.name
    readonly property string err: accountServices.actionErrorUser === user.name ? accountServices.actionError : ""
    Layout.fillWidth: true
    implicitHeight: aurCol.implicitHeight + 24
    radius: m3.corner(4)
    topLeftRadius: first ? m3.corner(20) : radius; topRightRadius: first ? m3.corner(20) : radius
    bottomLeftRadius: last ? m3.corner(20) : radius; bottomRightRadius: last ? m3.corner(20) : radius
    color: m3.glassy(m3.surfaceContainerHigh, 0.6)
    border.width: confirming ? 2 : 0
    border.color: m3.error
    Behavior on color { M3ColorAnim {} }

    ColumnLayout {
        id: aurCol
        x: 14; y: 12; width: parent.width - 28
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            UserAvatar {
                Layout.preferredWidth: 48; Layout.preferredHeight: 48
                path: aur.user.avatar || ""; rev: aur.user.self ? globalState.userAvatarRev : (aur.user.avatarRev || 0)
                name: aur.user.real || aur.user.name || ""
                fill: aur.user.admin ? m3.primaryContainer : m3.tertiaryContainer
                ink: aur.user.admin ? m3.inkPrimaryContainer : m3.inkTertiaryContainer
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                EText { role: "titleMedium"; emph: true; text: aur.user.real || aur.user.name || ""; Layout.fillWidth: true; elide: Text.ElideRight }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    EText { role: "bodyMedium"; color: m3.inkSurfaceVariant; text: "@" + (aur.user.name || "") }
                    Repeater {
                        model: [[aur.user.admin, tr("acc_admin"), m3.primaryContainer, m3.inkPrimaryContainer],
                                [!aur.user.admin, tr("acc_standard"), m3.surfaceContainerHighest, m3.inkSurfaceVariant],
                                [aur.user.self, tr("acc_you"), m3.tertiaryContainer, m3.inkTertiaryContainer],
                                [aur.user.online && !aur.user.self, tr("acc_online"), m3.secondaryContainer, m3.inkSecondaryContainer]]
                        Rectangle {
                            required property var modelData
                            visible: modelData[0]
                            width: visible ? badge.implicitWidth + 16 : 0; height: 22
                            radius: m3.corner(11)
                            color: modelData[2]
                            EText { id: badge; anchors.centerIn: parent; role: "labelMedium"; text: parent.modelData[1]; color: parent.modelData[3] }
                        }
                    }
                }
            }
            ELoading { size: 22; visible: aur.busy; running: aur.busy; color: m3.primary }
            EButton {
                size: "xs"; variant: "tonal"
                visible: !aur.user.self && !aur.confirming
                icon: aur.user.admin ? "remove_moderator" : "add_moderator"
                text: aur.user.admin ? tr("acc_remove_admin") : tr("acc_make_admin")
                enabled: accountServices.busyUser === "" && (!aur.user.admin || accountServices.canDemote(aur.user.name))
                opacity: enabled ? 1 : 0.5
                onClicked: accountServices.setAdmin(aur.user.name, !aur.user.admin)
            }
            EButton {
                size: "xs"; variant: "error"
                visible: !aur.user.self && !aur.confirming
                icon: "delete"; text: tr("acc_delete")
                enabled: accountServices.busyUser === ""
                opacity: enabled ? 1 : 0.5
                onClicked: aur.confirming = true
            }
        }
        EText {
            visible: aur.user.admin && !aur.user.self && !accountServices.canDemote(aur.user.name)
            Layout.fillWidth: true; role: "bodySmall"; color: m3.inkSurfaceVariant
            text: tr("acc_last_admin"); wrapMode: Text.WordWrap
        }
        EText {
            visible: aur.err !== ""
            Layout.fillWidth: true; role: "bodySmall"; color: m3.error
            text: aur.err; wrapMode: Text.WordWrap
        }
        ColumnLayout {
            visible: aur.confirming
            Layout.fillWidth: true
            spacing: 8
            EText {
                Layout.fillWidth: true; role: "bodyMedium"; wrapMode: Text.WordWrap; color: m3.error
                text: tr("acc_delete_q").arg(aur.user.name || "") + (aur.user.online ? " " + tr("acc_delete_online") : "")
            }
            Flow {
                Layout.fillWidth: true
                spacing: 8
                EButton { size: "xs"; variant: "error"; icon: "delete"; text: tr("acc_delete_files"); onClicked: { aur.confirming = false; accountServices.deleteUser(aur.user.name, true); } }
                EButton { size: "xs"; variant: "tonal"; icon: "folder"; text: tr("acc_keep_files"); onClicked: { aur.confirming = false; accountServices.deleteUser(aur.user.name, false); } }
                EButton { size: "xs"; variant: "text"; text: tr("acc_cancel"); onClicked: aur.confirming = false }
            }
        }
    }
}
