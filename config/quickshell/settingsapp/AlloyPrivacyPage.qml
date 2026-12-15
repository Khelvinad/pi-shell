import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import "../ui"

Item {
    id: privacyPage
    anchors.fill: parent
    property string networkResult: ""
    property string vpnResult: ""
    Process {
        id: vpnQuery
        running: false
        command: ["bash", "-c", "command -v nmcli >/dev/null || { echo 'NetworkManager CLI unavailable'; exit 1; }; timeout 3s nmcli -t -f NAME,TYPE connection show --active 2>&1 | head -n 80"]
        stdout: StdioCollector { onStreamFinished: privacyPage.vpnResult = text.trim().slice(0, 10000) || "No active NetworkManager connections returned." }
    }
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
            ESettingRow { label: "Camera activity"; EText { text: !globalState.alloyPrivacyObserved ? "Awaiting watcher" : globalState.privCamActive ? "Detected" : "None detected" } }
            ESettingRow { label: "Microphone activity"; EText { text: !globalState.alloyPrivacyObserved ? "Awaiting watcher" : globalState.privMicActive ? "Detected" : "None detected" } }
            ESettingRow { label: "Pi Shell recording"; EText { text: globalState.recActive ? "Active" : "Inactive" } }
            ESettingRow { label: "Notification quiet mode"; EText { text: globalState.alloyEffectiveDnd ? "On" : "Off" } }
        }
        ESection {
            title: "Privacy activity history"
            subtitle: "Optional in-memory history for this shell session. Enabling keeps the existing watcher active; no app names or activity records are written to disk. This is observed activity, not comprehensive capture auditing."
            ESettingRow {
                label: "Record session activity"
                ESwitch { checked: globalState.alloyPrivacyHistoryEnabled; onToggled: (v) => { globalState.alloyPrivacyHistoryEnabled = v; savePrefs(); } }
            }
            EButton { text: "Clear activity history"; onClicked: globalState.alloyPrivacyHistory = [] }
            EText { text: "No observed events"; visible: globalState.alloyPrivacyHistory.length === 0 }
            Repeater {
                model: globalState.alloyPrivacyHistory
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: eventCol.implicitHeight + 16
                    color: pal.alloyRaised; radius: 8
                    border.width: 1; border.color: ga(pal.alloyOutline, globalState.alloyOutlineStrength * 0.6)
                    ColumnLayout {
                        id: eventCol
                        anchors.fill: parent; anchors.margins: 8
                        EText { text: modelData.kind + " · " + modelData.phase; Layout.fillWidth: true; textFormat: Text.PlainText }
                        EText { text: Qt.formatDateTime(new Date(modelData.time), "MMM d HH:mm:ss") + (modelData.apps ? " · " + modelData.apps : ""); Layout.fillWidth: true; wrapMode: Text.WordWrap; textFormat: Text.PlainText; color: pal.alloySecondaryText }
                    }
                }
            }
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
            title: "Active network connections"
            subtitle: "NetworkManager-managed connections, including VPNs and WireGuard profiles when present. This is not a leak test or proof that all traffic uses a VPN."
            EButton { text: "Refresh connections"; enabled: !vpnQuery.running; onClicked: { privacyPage.vpnResult = ""; vpnQuery.running = true; } }
            TextArea {
                Layout.fillWidth: true; Layout.preferredHeight: 100
                visible: privacyPage.vpnResult !== ""
                readOnly: true; textFormat: TextEdit.PlainText
                text: privacyPage.vpnResult; wrapMode: TextEdit.Wrap
                font.family: globalState.fontSecondary; color: pal.alloyText
            }
        }
        ESection {
            title: "Clipboard retention"
            subtitle: "Optional expiration of unpinned text history. Pinned items remain until removed or evicted by the history limit. Does not clear the current system clipboard."
            ComboBox {
                Layout.fillWidth: true
                model: ["Never expire", "After 1 hour", "After 24 hours", "After 7 days"]
                currentIndex: [0, 1, 24, 168].indexOf(globalState.alloyClipboardExpiryHours)
                onActivated: (i) => { globalState.alloyClipboardExpiryHours = [0, 1, 24, 168][i]; savePrefs(); }
            }
            EButton { text: "Clear saved clipboard history"; onClicked: clipHistClear() }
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
