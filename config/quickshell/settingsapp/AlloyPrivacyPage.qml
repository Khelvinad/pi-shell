import QtQuick
import QtQuick.Layouts
import "../ui"

Item {
    anchors.fill: parent
    EPage {
        anchors.fill: parent
        anchors.leftMargin: 24; anchors.rightMargin: 12
        ESection {
            title: "Privacy center"
            subtitle: "Observed activity from the existing privacy watcher. Not a permission manager or proof that no application is capturing."
            ESettingRow { label: "Camera activity"; EText { text: globalState.privCamActive ? "Detected" : "None detected" } }
            ESettingRow { label: "Microphone activity"; EText { text: globalState.privMicActive ? "Detected" : "None detected" } }
            ESettingRow { label: "Pi Shell recording"; EText { text: globalState.recActive ? "Active" : "Inactive" } }
            ESettingRow { label: "Notification quiet mode"; EText { text: globalState.alloyEffectiveDnd ? "On" : "Off" } }
        }
    }
}
