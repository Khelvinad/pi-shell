import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../config/quickshell/ui" as Pi

ApplicationWindow {
    id: win
    visible: true
    width: 850
    height: 680
    minimumWidth: 600
    minimumHeight: 600
    title: "Pi Shell Alloy — isolated visual preview"
    color: canvasColor
    property var palettes: [
        ["#293c48","#17242d","#344955","#b7d4e2","#8ea9b7"],
        ["#343e31","#1d281f","#394e3d","#c4dcb5","#a0b4a2"],
        ["#45332d","#2b211e","#59413a","#e3b8a0","#bd9a89"],
        ["#3b3549","#242032","#4c435d","#d0c1e8","#a79ab9"]
    ]
    property var paletteRoles: palettes[theme.currentIndex]
    property color canvasColor: paletteRoles[0]
    property color surface: paletteRoles[1]
    property color raised: paletteRoles[2]
    property color ink: paletteRoles[3]
    property color outline: paletteRoles[4]
    property bool wifi: true
    property bool bluetooth: false
    component Glass: Rectangle {
        color: Qt.rgba(win.surface.r, win.surface.g, win.surface.b, 0.87)
        border.width: 1
        border.color: Qt.rgba(win.outline.r, win.outline.g, win.outline.b, 0.65)
        radius: 12
    }
    component LabelText: Text {
        color: win.ink
        font.pixelSize: 14
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            LabelText { text: "Alloy"; font.pixelSize: 28; font.bold: true; Layout.fillWidth: true }
            ComboBox { id: theme; model: ["Ocean","Forest","Ember","Violet"]; currentIndex: 0 }
        }
        LabelText { text: "Isolated preview · simulated controls and wallpaper palettes"; color: win.outline }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 16
            Glass {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 14
                    LabelText { text: "Control center"; font.pixelSize: 21; font.bold: true }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 160
                            Layout.preferredHeight: 100
                            color: win.wifi ? win.ink : win.raised
                            radius: 8
                            LabelText { anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 12; text: win.wifi ? "Wi-Fi · Connected" : "Wi-Fi · Off"; color: win.wifi ? win.surface : win.ink }
                            MouseArea { anchors.fill: parent; onClicked: win.wifi = !win.wifi }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 90
                            Layout.preferredHeight: 100
                            color: win.bluetooth ? win.ink : win.raised
                            radius: 8
                            LabelText { anchors.centerIn: parent; text: "Bluetooth"; color: win.bluetooth ? win.surface : win.ink }
                            MouseArea { anchors.fill: parent; onClicked: win.bluetooth = !win.bluetooth }
                        }
                    }
                    LabelText { text: "Volume · " + Math.round(volume.value * 100) + "%" }
                    Pi.AlloyMeter { Layout.fillWidth: true; Layout.preferredHeight: 24; fraction: volume.value; activeColor: win.ink; inactiveColor: win.raised }
                    Slider { id: volume; Layout.fillWidth: true; value: 0.65 }
                    LabelText { text: "Brightness · " + Math.round(bright.value * 100) + "%" }
                    Pi.AlloyMeter { Layout.fillWidth: true; Layout.preferredHeight: 24; fraction: bright.value; activeColor: win.ink; inactiveColor: win.raised }
                    Slider { id: bright; Layout.fillWidth: true; value: 0.8 }
                    Item { Layout.fillHeight: true }
                    Glass {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 88
                        LabelText { anchors.centerIn: parent; text: "Outlined widget · 3.2 GiB"; font.pixelSize: 22 }
                    }
                }
            }
            Glass {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 12
                    LabelText { text: "Activity"; font.pixelSize: 21; font.bold: true }
                    LabelText { text: "Today"; color: win.outline }
                    Repeater {
                        model: [["19:24","Download completed"],["19:12","Battery charged"],["18:46","New message"],["18:20","File transfer completed"]]
                        delegate: Item {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 67
                            Rectangle { x: 5; width: 1; height: parent.height; color: win.outline }
                            Rectangle { x: 1; y: 8; width: 9; height: 9; radius: 4.5; color: win.ink }
                            Rectangle {
                                x: 20; width: parent.width - x; height: parent.height
                                color: win.raised; radius: 7
                                Column {
                                    anchors.fill: parent; anchors.margins: 10; spacing: 5
                                    LabelText { text: modelData[0]; color: win.outline; font.pixelSize: 11 }
                                    LabelText { text: modelData[1]; width: parent.width; elide: Text.ElideRight }
                                }
                            }
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }
        Button { text: "Close preview"; Layout.alignment: Qt.AlignRight; onClicked: win.close() }
    }
}
