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
        ESection {
            title: "Notification archive"
            subtitle: "Optional local history of up to 100 app names and summaries. Bodies are not stored. Summaries may contain private information. Disabling clears the archive."
            ESettingRow {
                label: "Keep notification history"
                ESwitch { checked: globalState.alloyArchiveEnabled; onToggled: {
                    globalState.alloyArchiveEnabled = !globalState.alloyArchiveEnabled;
                    if (!globalState.alloyArchiveEnabled) alloyClearArchive();
                    savePrefs();
                } }
            }
            EButton { text: "Clear saved history"; onClicked: alloyClearArchive() }
        }
    }
}
