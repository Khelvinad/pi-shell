import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../ui"

ESection {
    id: zones
    title: "Window placement zones"
    subtitle: "Choose a floating window and preview a placement on its own monitor. Existing drag gestures, magnet rules and the overview are unchanged."
    property var windows: []
    property string message: ""
    property string selectedZone: "left"
    property string layoutKind: "halves"
    readonly property var zoneModels: ({
        halves: [["left", "Left", 0, 0, .5, 1], ["right", "Right", .5, 0, .5, 1]],
        quarters: [["topLeft", "1", 0, 0, .5, .5], ["topRight", "2", .5, 0, .5, .5], ["bottomLeft", "3", 0, .5, .5, .5], ["bottomRight", "4", .5, .5, .5, .5]],
        asym: [["wide", "Wide", 0, 0, 2/3, 1], ["narrow", "Narrow", 2/3, 0, 1/3, 1]],
        full: [["full", "Full", 0, 0, 1, 1]]
    })
    Process {
        id: zoneProcess
        property string action: "list"
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (zoneProcess.action === "list") {
                    try {
                        var rows = JSON.parse(text);
                        zones.windows = Array.isArray(rows) ? rows : [];
                        zones.message = zones.windows.length ? "Choose a window and a zone." : "No eligible floating windows.";
                    } catch (e) { zones.windows = []; zones.message = text.trim() || "Unable to list windows."; }
                } else zones.message = text.trim();
            }
        }
        onExited: (code, status) => { if (code !== 0 && !zones.message) zones.message = "Placement failed."; }
    }
    function run(action) {
        if (zoneProcess.running) return;
        var selected = windows[windowPicker.currentIndex];
        if (action === "apply" && !selected) return;
        var args = ["python3", Quickshell.env("HOME") + "/.config/hypr/scripts/alloy_zones.py", action];
        if (action === "apply") args.push("--address", selected.address, "--zone", selectedZone, "--gap", String(globalState.magnetGap));
        message = ""; zoneProcess.action = action; zoneProcess.command = args; zoneProcess.running = true;
    }
    RowLayout {
        Layout.fillWidth: true
        ComboBox {
            id: windowPicker
            Layout.fillWidth: true
            model: zones.windows.map(function(w) { return w.title + " · " + w.monitor; })
            enabled: !zoneProcess.running && zones.windows.length > 0
        }
        EButton { text: "Refresh"; enabled: !zoneProcess.running; onClicked: zones.run("list") }
    }
    ComboBox {
        Layout.fillWidth: true
        model: ["Halves", "Quarters", "Asymmetric", "Full work area"]
        onActivated: (i) => {
            zones.layoutKind = ["halves","quarters","asym","full"][i];
            zones.selectedZone = zones.zoneModels[zones.layoutKind][0][0];
        }
    }
    Rectangle {
        id: screenPreview
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(240, Math.max(120, width * (zones.windows[windowPicker.currentIndex] ?
            zones.windows[windowPicker.currentIndex].area[3] / zones.windows[windowPicker.currentIndex].area[2] : 9/16)))
        radius: m3.cPanel(12)
        color: pal.alloySurface
        border.width: 1; border.color: pal.alloyOutline
        Item {
            anchors.fill: parent; anchors.margins: 8
            Repeater {
                model: zones.zoneModels[zones.layoutKind]
                delegate: Rectangle {
                    required property var modelData
                    x: parent.width * modelData[2] + 3
                    y: parent.height * modelData[3] + 3
                    width: Math.max(0, parent.width * modelData[4] - 6)
                    height: Math.max(0, parent.height * modelData[5] - 6)
                    radius: 6
                    color: zones.selectedZone === modelData[0] ? pal.primaryCont : pal.alloyRaised
                    border.width: 1
                    border.color: zones.selectedZone === modelData[0] ? pal.primary : pal.alloyOutline
                    EText { anchors.centerIn: parent; text: parent.modelData[1]; color: zones.selectedZone === parent.modelData[0] ? pal.colorOnPrimaryCont : pal.alloyText }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: zones.selectedZone = parent.modelData[0] }
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        EText { Layout.fillWidth: true; text: zones.message; wrapMode: Text.WordWrap }
        EButton { text: "Place window"; enabled: !zoneProcess.running && windowPicker.currentIndex >= 0; onClicked: zones.run("apply") }
    }
}
