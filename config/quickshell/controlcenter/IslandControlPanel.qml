import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../panels"
import "../ui"

Item {
    id: islandControlPanel
    readonly property var eqRepeater: null
    anchors.fill: parent
    visible: unifiedFrame.islandMode && (globalState.islandControlOpen || opacity > 0.01)
    opacity: (unifiedFrame.islandMode && globalState.islandControlOpen) ? 1 : 0
    enabled: unifiedFrame.islandMode && globalState.islandControlOpen
    Behavior on opacity { M3NumberAnim {} }

    Item {
        id: islandControlContent
        width: unifiedFrame.islandControlContentWidth
        Behavior on width { M3SpringAnim { token: "spatialFast" } }
        readonly property real vertH: unifiedFrame.topBaseH + unifiedFrame.islandControlExtraH - 18
        x: unifiedFrame.barVertical
        ? (unifiedFrame.barAtRight ? (parent.width - width - 9) : 9)
        : (parent.width - width) / 2
        y: unifiedFrame.barVertical ? (parent.height - height) / 2 : (unifiedFrame.barAtBottom ? 10 : 8)
        height: unifiedFrame.barVertical ? vertH : Math.max(0, parent.height - 18)
        clip: true

        Loader {
            anchors.fill: parent
            z: 1000
            property bool isPerfMorphHost: true
            property real dimRadius: m3.cPanel(24)
            sourceComponent: perfMorphComp
        }
        HoverHandler {
            id: islandControlHover
            onHoveredChanged: {
                if (hovered) {
                    islandControlCloseTimer.stop();
                } else {
                    islandControlCloseTimer.restart();
                }
            }
        }
        Timer {
            id: islandControlCloseTimer
            interval: 350
            repeat: false
            onTriggered: {
                if (globalState.ncEditMode) return;
                if (!islandControlHover.hovered && !rightPanelContent.mediaPanel.eqDragging) globalState.islandControlOpen = false;
            }
        }
        Connections {
            target: globalState
            function onNcEditModeChanged() {
                if (!globalState.ncEditMode && !islandControlHover.hovered && globalState.islandControlOpen) islandControlCloseTimer.restart();
            }
            function onIslandControlPageChanged() {
                if (globalState.islandControlPage > 0 && globalState.ncEditMode) { globalState.ncEditMode = false; globalState.ncCcSelected = ""; }
            }
        }

        IslandControlPages { id: icPages;  }
    }
}
