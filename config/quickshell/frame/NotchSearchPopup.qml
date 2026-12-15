import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"

Item {
    id: notchSearchPopup
    property alias notchVSearchHolder: notchVSearchHolder
    property Item trigger: null
    readonly property Item anchorItem: trigger || topBarContent.searchBtn
    readonly property bool fromExtra: barEdges.hostOf(anchorItem) !== ""
    // the field goes inside the bulge only for vertical bars; horizontal bars type in their own search pill
    readonly property bool anchorVert: fromExtra ? !!anchorItem.vert : unifiedFrame.barVertical
    readonly property bool fieldInside: anchorVert
    readonly property bool fieldAtBottom: fieldInside && barEdges.bhAtBottom
    readonly property bool isOpen: globalState.notchSearchOpen && (!unifiedFrame.islandMode || fromExtra)
    readonly property real rowH: unifiedFrame.islandSearchRowH
    readonly property int resultCount: unifiedFrame.islandSearchResultCount
    readonly property real maxDepth: 420
    readonly property real targetDepth: Math.min(maxDepth, Math.max(rowH, resultCount * rowH) + 40)
    property bool clickGuard: false
    readonly property real natW: 440
    readonly property real bulgeW: natW * unifiedFrame.bulgeScale
    readonly property real fieldH: fieldInside ? unifiedFrame.vSearchFieldH : 0
    readonly property real scaledDepth: (targetDepth + fieldH) * unifiedFrame.bulgeScale
    x: barEdges.bulgeRect.x
    width: barEdges.bulgeRect.width
    height: barEdges.bulgeRect.height
    opacity: isOpen ? 1 : 0
    Behavior on opacity { BulgeFade { opening: notchSearchPopup.isOpen } }
    visible: opacity > 0.01
    enabled: isOpen
    y: barEdges.bulgeRect.y
    z: 1000
    clip: true

    HoverHandler {
        id: notchSearchPopupHover
        onHoveredChanged: unifiedFrame.searchResultsHovered = hovered && notchSearchPopup.isOpen
    }

    function reposition() {
        unifiedFrame.setBulgeUnder(notchSearchPopup, anchorItem, isOpen ? scaledDepth : 0);
    }
    onIsOpenChanged: reposition()
    onScaledDepthChanged: if (isOpen) reposition()

    Timer {
        interval: 220
        repeat: true
        running: notchSearchPopup.isOpen
        onTriggered: {
            if (!unifiedFrame.barHovered && !notchSearchPopupHover.hovered && !notchSearchPopup.clickGuard
                && !unifiedFrame.searchCatcherHovered
                && !globalState.notchSearchKeyboardOpen
                && !topBarContent.searchBtn.topSearchInputHome.topSearchInput.activeFocus)
            globalState.notchSearchOpen = false;
        }
    }
    Connections {
        target: unifiedFrame
        function onIslandModeChanged() { if (unifiedFrame.islandMode && !notchSearchPopup.fromExtra) globalState.notchSearchOpen = false; }
    }

    Item {
        width: notchSearchPopup.natW
        x: barEdges.bhVert ? (barEdges.bhAtLeft ? 0 : parent.width - width) : (parent.width - width) / 2
        // Vertical bar: follows the live bulge so the field stays put while the list resizes
        height: barEdges.bhVert ? parent.height / unifiedFrame.bulgeScale
                                         : notchSearchPopup.targetDepth + notchSearchPopup.fieldH
        scale: unifiedFrame.bulgeScale
        transformOrigin: barEdges.bulgeOrigin
        y: barEdges.bhVert ? (parent.height - height) / 2 : (barEdges.bhAtBottom ? parent.height - height : 0)
        Item {
            id: notchVSearchHolder
            visible: notchSearchPopup.fieldInside
            x: 10
            y: notchSearchPopup.fieldAtBottom ? parent.height - height - 6 : 6
            width: parent.width - 20
            height: notchSearchPopup.fieldH - 8
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 10
            anchors.topMargin: notchSearchPopup.fieldAtBottom ? 10 : 4 + notchSearchPopup.fieldH
            anchors.bottomMargin: notchSearchPopup.fieldAtBottom ? 4 + notchSearchPopup.fieldH : 10
            radius: m3.cBar(18)
            color: "transparent"
            clip: true

            ListView {
                RoundClip { target: nsSearchResultsList }
                id: nsSearchResultsList
                anchors.fill: parent
                anchors.margins: 0
                clip: true
                spacing: 0
                model: ScriptModel { objectProp: "rowKey"; values: notchSearchPopup.isOpen || !unifiedFrame.islandMode ? unifiedFrame.searchRows : [] }
                onCountChanged: Qt.callLater(positionViewAtBeginning)
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                property color appTitleColor: pal.textPrimary
                property color appIconColor:  pal.primary

                delegate: SearchResultRow {
                    list: nsSearchResultsList
                    guard: notchSearchPopup
                    onLaunched: globalState.notchSearchOpen = false
                }

                EmptyHint {
                    anchors.centerIn: parent
                    visible: nsSearchResultsList.count === 0
                    text: tr("nothing_here")
                    key: leftPanelContent.leftLauncherCard ? (globalState.searchMode + ":" + leftPanelContent.leftLauncherCard.searchQuery) : ""
                }
            }
        }
    }
}
