import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "../rightpanel"
import "../ui"

Item {
    id: rightPanelContent
    property alias cavaTimer: cavaTimer
    property alias mediaPanel: mediaPanel
    readonly property bool panelOpen: !unifiedFrame.islandMode && unifiedFrame.rightPanelEnabled && globalState.mediaMenuOpen
    z: 100
    width: Math.min(520, Math.max(360, parent.width - 24))
    height: Math.min(760, Math.max(420, parent.height - unifiedFrame.topH - unifiedFrame.bottomH - 24))
    x: 0
    opacity: panelOpen ? 1 : 0
    scale: panelOpen ? 1 : 0.96
    transformOrigin: Item.TopLeft
    Behavior on opacity { BulgeFade { opening: rightPanelContent.panelOpen } }
    Behavior on scale { M3SpringAnim { token: "spatialDefault"; epsilon: 0.002 } }
    Behavior on y { M3SpringAnim { token: "spatialDefault"; epsilon: 0.5 } }
    visible: opacity > 0.01
    enabled: panelOpen

    readonly property real popupBaseY: unifiedFrame.barAtBottom ? parent.height - unifiedFrame.bottomH - height : unifiedFrame.topH
    y: popupBaseY + (panelOpen ? 0 : -18)

    property bool animating: false
    onWidthChanged: {
        rightPanelContent.animating = true;
        rightPanelAnimGuard.restart();
    }
    Timer {
        id: rightPanelAnimGuard
        interval: 350
        repeat: false
        onTriggered: rightPanelContent.animating = false
    }

    Rectangle {
        anchors.fill: parent
        color: globalState.glassMode ? ga(pal.surface, currentFrameOpacity()) : pal.surface
        topLeftRadius: 0
        bottomLeftRadius: 0
        topRightRadius: m3.cPanel(20)
        bottomRightRadius: m3.cPanel(20)
        clip: true

        HoverHandler {
            id: rightPanelHover
            enabled: rightPanelContent.panelOpen
            onHoveredChanged: {
                if (hovered) mediaCloseTimer.stop()
                else if (!mediaPanel.eqDragging) mediaCloseTimer.restart()
            }
        }
        Timer {
            id: mediaCloseTimer
            interval: unifiedFrame.barHovered ? 220 : 180
            repeat: true
            running: rightPanelContent.panelOpen
            onTriggered: {
                if (!rightPanelHover.hovered && !unifiedFrame.barHovered && !mediaPanel.eqDragging)
                    globalState.mediaMenuOpen = false
            }
        }

        Timer {
            id: cavaTimer
            interval: 33
            running: globalState.cavaConsumerVisible || mediaPanel.opacity > 0
            repeat: true
            onTriggered: {
                mediaPanel.cavaPhase += 0.12;
                var usingReal = (Date.now() - mediaPanel.cavaLastRealTs) < 500;
                if (usingReal) return;
                var playing = globalState.mediaStatus === "Playing";
                var N = 18;
                var newCurrent = [];
                for (var i = 0; i < N; i++) {
                    var target = 0;
                    if (playing) {
                        var n1 = mediaPanel.noise(i * 0.30 + mediaPanel.cavaPhase * 1.1, 1.0);
                        var n2 = mediaPanel.noise(i * 0.65 + mediaPanel.cavaPhase * 1.7, 2.5);
                        var n3 = mediaPanel.noise(i * 1.1  + mediaPanel.cavaPhase * 0.8, 4.1);
                        var freq_envelope = Math.exp(-Math.pow((i / (N-1) - 0.35) * 2.0, 2));
                        target = (n1 * 0.50 + n2 * 0.35 + n3 * 0.15) * (0.4 + freq_envelope * 0.6);
                        if (Math.random() < 0.06) target = Math.min(1.0, target * 1.8);
                        target = Math.max(0.03, target);
                    }
                    var prev = globalState.cavaBars[i] || 0;
                    var lerp = target > prev ? 0.72 : 0.25;
                    newCurrent.push(prev + (target - prev) * lerp);
                }
                globalState.cavaBars = newCurrent;
                mediaPanel.repaintCava();
            }
        }

        Timer {
            id: waveFlowTimer
            interval: 40
            repeat: true
            running: globalState.waveConsumerVisible || mediaPanel.opacity > 0
            onTriggered: {
                globalState.wavePhase = (globalState.wavePhase + 0.10) % (Math.PI * 2);
            }
        }

        DesktopCavaProcess { id: desktopCavaProcess;  }

        CavaAudioProcess { id: cavaAudioProcess;  }

        MediaPanel { id: mediaPanel }

        Loader {
            id: controlPanelLoader
            anchors.fill: parent
            active: unifiedFrame.rightPanelEnabled && !unifiedFrame.islandMode
            source: Qt.resolvedUrl("ControlPanel.qml")
        }

        Row {
            id: rightPageDotsRow
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.topMargin: 8
            spacing: 6
            z: 10
            opacity: (globalState.mediaMenuOpen && !globalState.wifiViewOpen && !globalState.btDevicesViewOpen) ? 1 : 0
            visible: globalState.mediaMenuOpen && !globalState.wifiViewOpen && !globalState.btDevicesViewOpen
            Behavior on opacity { M3NumberAnim { duration: m3.durFast } }

            property color dotActiveColor:   pal.primary
            property color dotInactiveColor: Qt.rgba(pal.primary.r, pal.primary.g, pal.primary.b, 0.35)

            Repeater {
                model: 2
                Rectangle {
                    required property int index
                    width: globalState.rightPanelPage === index ? 14 : 6
                    height: 6; radius: m3.cPanel(3)
                    property bool isActive: globalState.rightPanelPage === index
                    color: isActive ? rightPageDotsRow.dotActiveColor : rightPageDotsRow.dotInactiveColor
                    Behavior on width { M3SpringAnim { token: "spatialFast" } }
                    Behavior on color { M3ColorAnim {} }
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: globalState.rightPanelPage = index
                    }
                }
            }
        }

        Loader {
            id: btDevicesPageLoader
            anchors.fill: parent
            z: 20
            active: unifiedFrame.rightPanelEnabled && !unifiedFrame.islandMode
            source: Qt.resolvedUrl("BluetoothPage.qml")
        }

        Loader {
            id: wifiPageLoader
            anchors.fill: parent
            z: 20
            active: unifiedFrame.rightPanelEnabled && !unifiedFrame.islandMode
            source: Qt.resolvedUrl("WifiPage.qml")
        }
    }
}
