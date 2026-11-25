import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Settings > Account: every human account on this machine, plus the new-account form
ESection {
    id: aus
    property bool adding: false
    title: tr("acc_users")
    subtitle: tr("acc_users_d")
    icon: "group"
    headerTrailing: [
        EButton {
            size: "s"; icon: "person_add"; text: tr("acc_new_add")
            visible: !aus.adding
            enabled: accountServices.busyUser === ""
            onClicked: aus.adding = true
        },
        EIconButton { icon: "refresh"; onClicked: accountServices.refresh() }
    ]
    Component.onCompleted: accountServices.refresh()

    Loader {
        Layout.fillWidth: true
        active: aus.adding
        visible: active
        sourceComponent: AccountCreateCard { onClosed: aus.adding = false }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        Repeater {
            model: accountServices.users
            AccountUserRow {
                required property var modelData
                required property int index
                user: modelData
                first: index === 0
                last: index === accountServices.users.length - 1
            }
        }
    }
}
