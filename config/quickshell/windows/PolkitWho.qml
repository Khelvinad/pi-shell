import QtQuick
import QtQuick.Layouts
import "../ui"

// Who authorizes: photo + name; chips to switch when several administrators can sign
ColumnLayout {
    id: pkw
    property string name: ""
    property string realName: ""
    property string avatar: ""
    property var identities: []
    signal picked(var id)
    spacing: 10

    Row {
        Layout.alignment: Qt.AlignHCenter
        spacing: 14
        UserAvatar {
            width: 56; height: 56
            anchors.verticalCenter: parent.verticalCenter
            path: pkw.avatar
            rev: pkw.name === globalState.lockUsername ? globalState.userAvatarRev : 0
            name: pkw.realName !== "" ? pkw.realName : pkw.name
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            EText { role: "titleLarge"; emph: true; text: pkw.realName !== "" ? pkw.realName : pkw.name }
            EText { role: "bodyMedium"; color: pal.colorOnSurfVar; text: "@" + pkw.name }
        }
    }
    Flow {
        Layout.fillWidth: true
        visible: pkw.identities.length > 1
        spacing: 6
        EText { role: "labelMedium"; color: pal.colorOnSurfVar; text: tr("pk_as"); height: 32; verticalAlignment: Text.AlignVCenter }
        Repeater {
            model: pkw.identities
            EChip {
                required property var modelData
                chipH: 32
                text: modelData.string || ("" + modelData.id)
                icon: "person"
                filter: false
                selected: text === pkw.name
                onClicked: pkw.picked(modelData)
            }
        }
    }
}
