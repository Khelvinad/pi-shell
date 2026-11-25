import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"

// M3E button group: Record + screenshot / mic / DND toggles; shapes morph, neighbours make room on press
Item {
    id: gmActions
    visible: gamingWindow.modOn("actions")
    Layout.fillWidth: true
    implicitHeight: 56
    property int pressedIdx: -1
    readonly property real gap: 6
    // toggles get narrower in a narrow column so Record keeps room for its label
    readonly property real sq: width < 380 ? 50 : 60
    // neighbour-aware widths: the pressed toggle grows, the others give way; Record takes the rest
    function grow(i) { return pressedIdx === i ? 1.12 : pressedIdx === 0 ? 0.92 : 1; }
    Spring { id: w1; token: "spatialFast"; target: gmActions.grow(1) }
    Spring { id: w2; token: "spatialFast"; target: gmActions.grow(2) }
    Spring { id: w3; token: "spatialFast"; target: gmActions.grow(3) }
    function actW(i) { return sq * (i === 1 ? w1.value : i === 2 ? w2.value : w3.value); }

    Row {
        anchors.fill: parent
        spacing: gmActions.gap

        Rectangle {
            id: gmRecCta
            readonly property bool on: globalState.recBusy
            width: Math.max(0, gmActions.width - gmActions.actW(1) - gmActions.actW(2) - gmActions.actW(3) - 3 * gmActions.gap)
            height: gmActions.height
            Spring { id: recR; token: "spatialFast"; target: recMa.pressed ? 12 : gmRecCta.on ? 18 : (recHov.hovered ? 22 : gmActions.height / 2) }
            radius: recR.value
            color: on ? m3.errorContainer : m3.primary
            Behavior on color { M3ColorAnim {} }
            StateLayer { anchors.fill: parent; radius: parent.radius; color: gmRecCta.on ? m3.inkErrorContainer : m3.inkPrimary; hovered: recHov.hovered; pressed: recMa.pressed }
            Row {
                anchors.centerIn: parent
                spacing: 8
                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22; height: 22
                    // recording: pulsing red dot; idle: record icon
                    Rectangle {
                        anchors.centerIn: parent
                        visible: gmRecCta.on
                        width: 12; height: 12; radius: 6
                        color: m3.error
                        SequentialAnimation on opacity {
                            running: gmRecCta.on && gamingWindow.shown; loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 600 } NumberAnimation { to: 1; duration: 600 }
                        }
                    }
                    EIcon { anchors.centerIn: parent; visible: !gmRecCta.on; name: "radio_button_checked"; size: 22; color: m3.inkPrimary }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, gmRecCta.width - 48)
                    elide: Text.ElideRight
                    text: globalState.recSaving ? tr("rec_saving")
                        : globalState.recActive ? globalState.recFmt(globalState.recElapsedMs)
                        : tr("gm_record")
                    font.family: globalState.fontPrimary; font.pixelSize: Math.round(15 * globalState.fontScale); font.weight: Font.Bold
                    font.features: { "tnum": 1 }
                    color: gmRecCta.on ? m3.inkErrorContainer : m3.inkPrimary
                }
            }
            HoverHandler { id: recHov }
            MouseArea {
                id: recMa
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onPressedChanged: gmActions.pressedIdx = pressed ? 0 : -1
                onClicked: globalState.recToggle("gaming")
            }
        }

        Repeater {
            model: [
                { key: "shot", label: "screenshot" },
                { key: "mic" },
                { key: "dnd" }
            ]
            delegate: Rectangle {
                id: gmAct
                required property var modelData
                required property int index
                readonly property string key: modelData.key
                readonly property bool on: key === "mic" ? globalState.isMicMuted : key === "dnd" ? globalState.dndEnabled : false
                readonly property int myIdx: index + 1
                width: gmActions.actW(myIdx)
                height: gmActions.height
                Spring { id: aR; token: "spatialFast"; target: aMa.pressed ? 10 : gmAct.on ? 16 : (aHov.hovered ? 20 : gmActions.sq / 2) }
                radius: aR.value
                color: on ? m3.tertiary : m3.secondaryContainer
                Behavior on color { M3ColorAnim {} }
                StateLayer { anchors.fill: parent; radius: parent.radius; color: gmAct.on ? m3.inkTertiary : m3.inkSecondaryContainer; hovered: aHov.hovered; pressed: aMa.pressed }
                FadeIcon {
                    anchors.centerIn: parent
                    text: gmAct.key === "shot" ? "screenshot_monitor"
                        : gmAct.key === "mic" ? (gmAct.on ? "mic_off" : "mic")
                        : (gmAct.on ? "notifications_off" : "notifications")
                    font.family: m3.symbols; font.pixelSize: 24
                    color: gmAct.on ? m3.inkTertiary : m3.inkSecondaryContainer
                }
                HoverHandler { id: aHov }
                MouseArea {
                    id: aMa
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onPressedChanged: gmActions.pressedIdx = pressed ? gmAct.myIdx : -1
                    onClicked: {
                        if (gmAct.key === "shot") gamingWindow.capture();
                        else if (gmAct.key === "mic") globalState.toggleMicMute();
                        else globalState.toggleDnd();
                    }
                }
            }
        }
    }
}
