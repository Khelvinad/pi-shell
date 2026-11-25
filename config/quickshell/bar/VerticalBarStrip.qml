import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"

Item {
    id: vBarStrip
    property alias barVGroupCenter: barVGroupCenter
    property alias barVGroupIsland: barVGroupIsland
    property alias barVGroupLeft: barVGroupLeft
    property alias barVGroupRight: barVGroupRight
    property alias vIslandCol: vIslandCol
    property alias vNotchTopCol: vNotchTopCol
    property alias vStripHover: vStripHover
    visible: unifiedFrame.barVertical
    readonly property bool panelOpen: (unifiedFrame.islandMode && globalState.islandControlOpen)
    || (!unifiedFrame.islandMode && globalState.ncFusedOpen)
    opacity: panelOpen ? 0 : 1
    enabled: visible && !panelOpen
    Behavior on opacity { M3NumberAnim {} }
    width: unifiedFrame.topBaseH
    x: unifiedFrame.barAtRight ? (parent.width - width) : 0
    y: 0
    height: parent.height
    HoverHandler { id: vStripHover }

    Item {
        width: parent.width / unifiedFrame.barScale
        height: parent.height / unifiedFrame.barScale
        scale: unifiedFrame.barScale
        transformOrigin: Item.TopLeft

        ColumnLayout {
            id: vIslandCol
            visible: unifiedFrame.islandMode
            x: (parent.width - width) / 2
            y: (parent.height - height) / 2
            spacing: globalState.barModuleGap
            Behavior on y {
                enabled: !globalState.desktopZoomBusy && unifiedFrame.startupSettled
                M3SpringAnim { token: "spatialDefault" }
            }
            ColumnLayout {
                id: barVGroupIsland
                Layout.alignment: Qt.AlignHCenter
                readonly property bool pillsOn: globalState.shellMode === "pills"
                readonly property bool pillsVert: true
                readonly property real pillThick: globalState.pillThickU(globalState.barSize)
                readonly property real pillPad: globalState.pillPadU(globalState.barSize)
                spacing: globalState.pillSpacing(globalState.barSize, pillsOn)
            }
        }

        Item {
            id: vNotchArea
            visible: !unifiedFrame.islandMode
            anchors.fill: parent
            anchors.topMargin: 26
            anchors.bottomMargin: 26
            ColumnLayout {
                id: vNotchTopCol
                x: (parent.width - width) / 2
                y: 0
                spacing: globalState.pillSpacing(globalState.barSize, globalState.shellMode === "pills")
                ColumnLayout {
                    id: barVGroupLeft
                    Layout.alignment: Qt.AlignHCenter
                    readonly property bool pillsOn: globalState.shellMode === "pills"
                    readonly property bool pillsVert: true
                    readonly property real pillThick: globalState.pillThickU(globalState.barSize)
                    readonly property real pillPad: globalState.pillPadU(globalState.barSize)
                    spacing: globalState.pillSpacing(globalState.barSize, pillsOn)
                }
            }
            ColumnLayout {
                id: barVGroupCenter
                x: (parent.width - width) / 2
                y: (parent.height - height) / 2
                readonly property bool pillsOn: globalState.shellMode === "pills"
                readonly property bool pillsVert: true
                readonly property real pillThick: globalState.pillThickU(globalState.barSize)
                readonly property real pillPad: globalState.pillPadU(globalState.barSize)
                spacing: globalState.pillSpacing(globalState.barSize, pillsOn)
            }
            ColumnLayout {
                id: barVGroupRight
                x: (parent.width - width) / 2
                y: parent.height - height
                readonly property bool pillsOn: globalState.shellMode === "pills"
                readonly property bool pillsVert: true
                readonly property real pillThick: globalState.pillThickU(globalState.barSize)
                readonly property real pillPad: globalState.pillPadU(globalState.barSize)
                spacing: globalState.pillSpacing(globalState.barSize, pillsOn)
            }
        }
    }
}
