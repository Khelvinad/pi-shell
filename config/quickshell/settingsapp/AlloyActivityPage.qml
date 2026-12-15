import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../ui"
import "../state/AlloyRules.js" as AlloyRules

Item {
    id: activity
    anchors.fill: parent
    property string message: ""
    readonly property var ruleTriggers: ["Recording", "Gaming panel open", "Low battery", "Focus active", "Always", "Observed camera use", "Observed microphone use", "Media playing"]
    readonly property var ruleConditions: ["Any power state", "Plugged in", "On battery"]
    readonly property var ruleActions: ["Quiet notifications", "Reduce wave animation to 15 FPS"]
    function ruleLabel(r) {
        return ruleTriggers[AlloyRules.triggers.indexOf(r.trigger)] + " · " +
            ruleConditions[AlloyRules.conditions.indexOf(r.condition)] + " → " +
            ruleActions[AlloyRules.actions.indexOf(r.action)];
    }
    function addRule() {
        var next = AlloyRules.sanitize(globalState.alloyRules.concat([{
            trigger: AlloyRules.triggers[ruleTrigger.currentIndex],
            condition: AlloyRules.conditions[ruleCondition.currentIndex],
            action: AlloyRules.actions[ruleAction.currentIndex], enabled: true
        }]));
        if (next.length === globalState.alloyRules.length) { message = "Rule already exists or limit reached."; return; }
        globalState.alloyRules = next; savePrefs();
    }
    property string layoutResult: ""
    property string scratchResult: ""
    property var scratchWindows: []
    Process {
        id: scratchProcess
        property string action: "list"
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (scratchProcess.action === "list") {
                    try {
                        var rows = JSON.parse(text);
                        activity.scratchWindows = Array.isArray(rows) ? rows : [];
                        activity.scratchResult = activity.scratchWindows.length ? "Select a window." : "No eligible windows.";
                    } catch (e) { activity.scratchWindows = []; activity.scratchResult = "Unable to list windows."; }
                } else activity.scratchResult = text.trim();
            }
        }
        onExited: (code, status) => {
            if (code !== 0 && !activity.scratchResult) activity.scratchResult = "Scratchpad operation failed.";
        }
    }
    function scratchAction(action) {
        if (scratchProcess.running) return;
        var name = scratchName.text.trim();
        if (action !== "list" && !/^[A-Za-z0-9][A-Za-z0-9_-]{0,31}$/.test(name)) {
            scratchResult = "Enter a scratchpad name using letters, numbers, hyphens or underscores."; return;
        }
        var selected = scratchWindows[scratchChoice.currentIndex];
        if ((action === "store" || action === "release") && !selected) { scratchResult = "Select a window first."; return; }
        var args = ["python3", Quickshell.env("HOME") + "/.config/hypr/scripts/alloy_scratchpad.py", action];
        if (action !== "list") args.push("--name", name);
        if (action === "store" || action === "release") args.push("--address", selected.address);
        scratchResult = "";
        scratchProcess.action = action;
        scratchProcess.command = args;
        scratchProcess.running = true;
    }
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
        var name = layoutName.text.trim();
        if (name && !/^[A-Za-z0-9][A-Za-z0-9_-]{0,47}$/.test(name)) {
            layoutResult = "Use 1–48 letters, numbers, hyphens or underscores.";
            return;
        }
        if (name) args.push("--name", name);
        layoutProcess.command = args;
        layoutProcess.running = true;
    }
    function saveActivity() {
        var name = nameField.text.trim().slice(0, 48);
        if (!name || !globalState.currentWallpaper) { message = "Enter a name and select a wallpaper first."; return; }
        var next = globalState.alloyActivities.filter(function(a) { return a.name !== name; });
        if (next.length >= 20) { message = "Remove a profile before adding another."; return; }
        next.push({name: name, wallpaper: globalState.currentWallpaper, quiet: globalState.dndEnabled,
            rules: {recording: globalState.alloyQuietRecording, gaming: globalState.alloyQuietGaming,
                    lowBattery: globalState.alloyQuietLowBattery, onBattery: globalState.alloyQuietOnBattery},
            customRules: AlloyRules.sanitize(globalState.alloyRules),
            rulesPaused: globalState.alloyRulesPaused, widgets: alloyCaptureActivityWidgets()});
        globalState.alloyActivities = next; savePrefs(); nameField.clear(); message = "Activity saved.";
    }
    function activate(a) {
        var exists = (globalState.wallpaperList || []).some(function(w) { return w.path === a.wallpaper; });
        if (!exists && a.wallpaper !== globalState.currentWallpaper) { message = "The saved wallpaper is unavailable."; return; }
        message = "Activity selected; applying wallpaper and saved widget preferences.";
        alloyActivateActivity(a);
    }
    EPage {
        anchors.fill: parent
        anchors.leftMargin: 24; anchors.rightMargin: 12
        ESection {
            title: "Activity profiles"
            subtitle: "Save wallpaper, desktop widget positions and visibility, quiet preferences and custom automation rules. Fonts and bar layouts are not included in the activity-specific snapshot."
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
            ESettingRow {
                label: "Quiet while gaming panel is open"
                ESwitch { checked: globalState.alloyQuietGaming; onToggled: (v) => { globalState.alloyQuietGaming = v; savePrefs(); } }
            }
            ESettingRow {
                label: "Quiet when battery is low"
                ESwitch { checked: globalState.alloyQuietLowBattery; onToggled: (v) => { globalState.alloyQuietLowBattery = v; savePrefs(); } }
            }
            ESettingRow {
                label: "Quiet on battery power"
                ESwitch { checked: globalState.alloyQuietOnBattery; onToggled: (v) => { globalState.alloyQuietOnBattery = v; savePrefs(); } }
            }
            EText { text: globalState.alloyEffectiveDnd ? "Notifications are quiet" : "Notifications are enabled" }
            EText { text: "Rules use existing shell state; no additional daemon or polling."; Layout.fillWidth: true; wrapMode: Text.WordWrap }
        }
        ESection {
            title: "Custom automation rules"
            subtitle: "While a condition matches, the selected policy applies. It ends automatically when the condition stops matching. No commands or additional polling."
            ESettingRow {
                label: "Pause custom rules"
                ESwitch { checked: globalState.alloyRulesPaused; onToggled: (v) => { globalState.alloyRulesPaused = v; savePrefs(); } }
            }
            EText { text: "While" }
            ComboBox { id: ruleTrigger; Layout.fillWidth: true; model: activity.ruleTriggers }
            EText { text: "And" }
            ComboBox { id: ruleCondition; Layout.fillWidth: true; model: activity.ruleConditions }
            EText { text: "Apply" }
            ComboBox { id: ruleAction; Layout.fillWidth: true; model: activity.ruleActions }
            EButton { text: "Add rule"; enabled: globalState.alloyRules.length < 24; onClicked: activity.addRule() }
            Repeater {
                model: globalState.alloyRules
                delegate: RowLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    EText { text: activity.ruleLabel(modelData); wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    ESwitch { checked: modelData.enabled; onToggled: (v) => {
                        var next = globalState.alloyRules.slice();
                        next[index] = Object.assign({}, next[index], {enabled: v});
                        globalState.alloyRules = next; savePrefs();
                    } }
                    EButton { text: "Remove"; onClicked: {
                        var next = globalState.alloyRules.slice();
                        next.splice(index, 1);
                        globalState.alloyRules = next; savePrefs();
                    } }
                }
            }
            EText { text: globalState.alloyEconomyWave ? "Economy wave policy active" : "Normal wave animation"; wrapMode: Text.WordWrap; Layout.fillWidth: true }
        }
        ESection {
            title: "Window layout"
            subtitle: "Save named layouts. Restore session reopens eligible missing apps, waits briefly, then places uniquely matched windows. Application documents and ambiguous matches cannot be restored. The local snapshots contain window titles."
            TextField {
                id: layoutName
                Layout.fillWidth: true; maximumLength: 48
                placeholderText: "Layout name (blank = default)"
                enabled: !layoutProcess.running
            }
            ESwitch { id: moveWorkspaces; checked: false; onToggled: (v) => checked = v }
            EText { text: "Allow restore across numbered workspaces" }
            Flow {
                Layout.fillWidth: true; spacing: 8
                EButton { text: "Save layout"; enabled: !layoutProcess.running; onClicked: activity.layoutAction("save", false) }
                EButton { text: "Reopen missing apps"; enabled: !layoutProcess.running; onClicked: activity.layoutAction("reopen", false) }
                EButton { text: "Restore layout"; enabled: !layoutProcess.running; onClicked: activity.layoutAction("restore", moveWorkspaces.checked) }
                EButton { text: "Restore session"; enabled: !layoutProcess.running; onClicked: activity.layoutAction("session", moveWorkspaces.checked) }
                EButton { text: "Clear snapshot"; enabled: !layoutProcess.running; onClicked: activity.layoutAction("clear", false) }
            }
            EText { text: activity.layoutResult; visible: text !== ""; Layout.fillWidth: true; wrapMode: Text.WordWrap }
        }
        ESection {
            title: "Named scratchpads"
            subtitle: "Move a selected existing window to a named special workspace. Toggle it on demand or return it to the current normal workspace. Your existing Super+S scratchpad is unchanged."
            TextField { id: scratchName; Layout.fillWidth: true; maximumLength: 32; placeholderText: "Scratchpad name"; enabled: !scratchProcess.running }
            ComboBox {
                id: scratchChoice
                Layout.fillWidth: true
                model: activity.scratchWindows.map(function(w) { return w.title + " · " + w.workspace; })
                enabled: !scratchProcess.running && activity.scratchWindows.length > 0
            }
            Flow {
                Layout.fillWidth: true; spacing: 8
                EButton { text: "Refresh windows"; enabled: !scratchProcess.running; onClicked: activity.scratchAction("list") }
                EButton { text: "Store"; enabled: !scratchProcess.running && scratchChoice.currentIndex >= 0; onClicked: activity.scratchAction("store") }
                EButton { text: "Toggle"; enabled: !scratchProcess.running; onClicked: activity.scratchAction("toggle") }
                EButton { text: "Release"; enabled: !scratchProcess.running && scratchChoice.currentIndex >= 0; onClicked: activity.scratchAction("release") }
            }
            EText { text: activity.scratchResult; Layout.fillWidth: true; wrapMode: Text.WordWrap }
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
