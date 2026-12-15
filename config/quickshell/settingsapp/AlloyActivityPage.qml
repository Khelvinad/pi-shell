import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../ui"

Item {
    id: activity
    anchors.fill: parent
    property string message: ""
    property string layoutResult: ""
    Process {
        id: layoutProcess
        running: false
        stdout: SplitParser { onRead: (line) => activity.layoutResult = line }
        onExited: (code, status) => {
            if (code !== 0 && !activity.layoutResult) activity.layoutResult = "Layout operation failed."
        }
    }
    function layoutAction(action, crossWorkspace) {
        if (layoutProcess.running) return;
        layoutResult = "";
        var args = ["python3", Quickshell.env("HOME") + "/.config/hypr/scripts/alloy_session.py", action];
        if (crossWorkspace) args.push("--move-workspaces");
        layoutProcess.command = args;
        layoutProcess.running = true;
    }
    function saveActivity() {
        var name = nameField.text.trim().slice(0, 48);
        if (!name || !globalState.currentWallpaper) { message = "Enter a name and select a wallpaper first."; return; }
        var next = globalState.alloyActivities.filter(function(a) { return a.name !== name; });
        if (next.length >= 20) { message = "Remove a profile before adding another."; return; }
        next.push({name: name, wallpaper: globalState.currentWallpaper, quiet: globalState.dndEnabled});
        globalState.alloyActivities = next; savePrefs(); nameField.clear(); message = "Activity saved.";
    }
    function activate(a) {
        var exists = (globalState.wallpaperList || []).some(function(w) { return w.path === a.wallpaper; });
        if (!exists && a.wallpaper !== globalState.currentWallpaper) { message = "The saved wallpaper is unavailable."; return; }
        globalState.dndEnabled = a.quiet;
        if (a.wallpaper !== globalState.currentWallpaper) applyWallpaperSmooth(a.wallpaper);
        message = "Activity selected.";
    }
    EPage {
        anchors.fill: parent
        anchors.leftMargin: 24; anchors.rightMargin: 12
        ESection {
            title: "Activity profiles"
            subtitle: "Save the current wallpaper profile and notification preference. Existing wallpaper settings restore through the original profile service."
            RowLayout {
                Layout.fillWidth: true
                TextField { id: nameField; Layout.fillWidth: true; placeholderText: "Activity name"; maximumLength: 48; onAccepted: activity.saveActivity() }
                EButton { text: "Save current"; onClicked: activity.saveActivity() }
            }
            Repeater {
                model: globalState.alloyActivities
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    EText { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight }
                    EButton { text: "Activate"; onClicked: activity.activate(modelData) }
                    EButton { text: "Remove"; variant: "outlined"; onClicked: {
                        var name = modelData.name;
                        globalState.alloyActivities = globalState.alloyActivities.filter(function(a) { return a.name !== name; });
                        savePrefs();
                    } }
                }
            }
            EText { Layout.fillWidth: true; text: activity.message; visible: text !== ""; wrapMode: Text.WordWrap }
        }
        ESection {
            title: "Focus session"
            subtitle: "Temporarily quiet notifications without changing your normal DND preference."
            RowLayout {
                Layout.fillWidth: true
                SpinBox { id: minutes; from: 1; to: 120; value: 25; editable: true; enabled: !globalState.alloyFocusActive }
                EText { text: "minutes"; Layout.fillWidth: true }
                EButton { text: globalState.alloyFocusActive ? "End focus" : "Start focus"; onClicked: {
                    if (globalState.alloyFocusActive) globalState.alloyStopFocus(); else globalState.alloyStartFocus(minutes.value);
                } }
            }
            EText { text: globalState.alloyFocusActive ? "Ends at " + Qt.formatDateTime(new Date(globalState.alloyFocusUntil), "HH:mm") : "No active focus session" }
        }
        ESection {
            title: "Automation"
            subtitle: "Event-based quiet mode; does not alter your manual notification preference."
            ESettingRow {
                label: "Quiet notifications while recording"
                ESwitch { checked: globalState.alloyQuietRecording; onToggled: {
                    globalState.alloyQuietRecording = !globalState.alloyQuietRecording; savePrefs();
                } }
            }
            EText { text: globalState.alloyEffectiveDnd ? "Notifications are quiet" : "Notifications are enabled" }
        }
        ESection {
            title: "Window layout"
            subtitle: "Save and restore already running, uniquely matched windows. Does not reopen apps or documents. The local snapshot contains window titles; clear it when no longer needed."
            ESwitch { id: moveWorkspaces; checked: false; onToggled: checked = !checked }
            EText { text: "Allow restore across numbered workspaces" }
            Flow {
                Layout.fillWidth: true; spacing: 8
                EButton { text: "Save layout"; enabled: !layoutProcess.running; onClicked: activity.layoutAction("save", false) }
                EButton { text: "Restore layout"; enabled: !layoutProcess.running; onClicked: activity.layoutAction("restore", moveWorkspaces.checked) }
                EButton { text: "Clear snapshot"; enabled: !layoutProcess.running; onClicked: activity.layoutAction("clear", false) }
            }
            EText { text: activity.layoutResult; visible: text !== ""; Layout.fillWidth: true; wrapMode: Text.WordWrap }
        }
        ESection {
            title: "Quick notes"
            subtitle: "Local plain text in shell preferences. Do not store secrets here."
            TextArea {
                id: note
                Layout.fillWidth: true; Layout.preferredHeight: 150
                text: globalState.alloyNote
                wrapMode: TextEdit.Wrap
                placeholderText: "Write a note..."
                font.family: globalState.fontPrimary
            }
            EButton { text: "Save note"; onClicked: { globalState.alloyNote = note.text.slice(0, 16000); note.text = globalState.alloyNote; savePrefs(); activity.message = "Note saved."; } }
        }
    }
}
