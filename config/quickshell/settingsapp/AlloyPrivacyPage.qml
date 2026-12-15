import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import "../ui"

Item {
    id: privacyPage
    anchors.fill: parent
    property string networkResult: ""
    Process {
        id: networkQuery
        running: false
        command: ["bash", "-c", "command -v ss >/dev/null || { echo 'ss is not installed'; exit 1; }; timeout 3s ss -H -lntup 2>&1 | head -n 100"]
        stdout: StdioCollector { onStreamFinished: privacyPage.networkResult = text.trim().slice(0, 18000) || "No listening sockets returned." }
        onExited: (code, status) => {
            if (code !== 0 && !privacyPage.networkResult) privacyPage.networkResult = "Unable to inspect listening sockets.";
        }
    }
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
            title: "Listening sockets"
            subtitle: "Read-only snapshot of local TCP/UDP listening sockets. Process names are shown only when Linux permits access. No sudo, active probing, background polling or stored history."
            RowLayout {
                Layout.fillWidth: true
                EButton { text: "Refresh snapshot"; enabled: !networkQuery.running; onClicked: { privacyPage.networkResult = ""; networkQuery.running = true; } }
                EButton { text: "Clear"; enabled: !networkQuery.running; onClicked: privacyPage.networkResult = "" }
            }
            TextArea {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(260, Math.max(60, implicitHeight))
                visible: privacyPage.networkResult.length > 0
                readOnly: true
                text: privacyPage.networkResult
                textFormat: TextEdit.PlainText
                wrapMode: TextEdit.Wrap
                font.family: globalState.fontSecondary
                color: pal.alloyText
            }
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
