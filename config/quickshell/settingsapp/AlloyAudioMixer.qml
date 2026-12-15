import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../ui"

ESection {
    id: mixer
    title: "Application audio mixer"
    subtitle: "Adjust individual playback streams without changing the system output volume. Refresh on demand; no background audio polling."
    property var streams: []
    property string statusMessage: ""
    readonly property var selected: streams[picker.currentIndex] || null
    Process {
        id: query
        property string action: "list"
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (query.action === "list") {
                    try {
                        var rows = JSON.parse(text);
                        mixer.streams = Array.isArray(rows) ? rows : [];
                        mixer.statusMessage = mixer.streams.length ? "Select an active stream." : "No active playback streams.";
                    } catch (e) { mixer.streams = []; mixer.statusMessage = text.trim() || "Unable to list streams."; }
                } else mixer.statusMessage = text.trim();
            }
        }
        onExited: (code, status) => { if (code !== 0 && !mixer.statusMessage) mixer.statusMessage = "Audio operation failed."; }
    }
    function run(action, value) {
        if (query.running || (action !== "list" && !selected)) return;
        var args = ["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/alloy_mixer.py", action];
        if (action !== "list") args.push("--id", String(selected.id), "--token", selected.token, "--value", String(value));
        statusMessage = ""; query.action = action; query.command = args; query.running = true;
    }
    onSelectedChanged: if (level) level.value = selected ? Math.min(100, selected.volume) : 0
    RowLayout {
        Layout.fillWidth: true
        ComboBox {
            id: picker
            Layout.fillWidth: true
            model: mixer.streams.map(function(r) { return r.name + (r.media && r.media !== r.name ? " · " + r.media : ""); })
            enabled: !query.running && mixer.streams.length > 0
        }
        EButton { text: "Refresh"; enabled: !query.running; onClicked: mixer.run("list", 0) }
    }
    EText { text: mixer.selected ? "Last measured: " + mixer.selected.volume + "% · " + (mixer.selected.muted ? "Muted" : "Unmuted") : "No stream selected" }
    AlloyMeter {
        Layout.fillWidth: true; Layout.preferredHeight: 22
        fraction: level.value / 100; activeColor: pal.primary; inactiveColor: pal.alloyHigh
    }
    RowLayout {
        Layout.fillWidth: true
        Slider { id: level; Layout.fillWidth: true; from: 0; to: 100; stepSize: 1; enabled: mixer.selected !== null && !query.running }
        EText { text: Math.round(level.value) + "%" }
        EButton { text: "Apply volume"; enabled: mixer.selected !== null && !query.running; onClicked: mixer.run("volume", Math.round(level.value)) }
    }
    Flow {
        Layout.fillWidth: true; spacing: 8
        EButton { text: "Mute"; enabled: mixer.selected !== null && !query.running; onClicked: mixer.run("mute", 1) }
        EButton { text: "Unmute"; enabled: mixer.selected !== null && !query.running; onClicked: mixer.run("mute", 0) }
    }
    EText { Layout.fillWidth: true; text: mixer.statusMessage; wrapMode: Text.WordWrap }
}
