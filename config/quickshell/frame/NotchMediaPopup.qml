import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../widgets"

Item {
    id: notchMediaPopup
    property Item trigger: null
    readonly property Item anchorItem: trigger || barModuleAnchor("audio")
    property alias nbEqRepeater: mxCard.eqRep
    property alias notchMediaPopupHover: notchMediaPopupHover
    readonly property bool isOpen: globalState.notchMediaOpen
    readonly property bool compact: unifiedFrame.islandMode && barEdges.hostOf(anchorItem) === ""
    onScaledDepthChanged: if (isOpen) unifiedFrame.setBulgeUnder(notchMediaPopup, anchorItem, scaledDepth)
    onNatWChanged: if (isOpen) unifiedFrame.setBulgeUnder(notchMediaPopup, anchorItem, scaledDepth)
    readonly property bool vert: notchMediaPopup.anchorItem.vert
    readonly property real fullDepth: compact ? (notchMediaPopup.vert ? 380 : 212)
    : (notchMediaPopup.vert ? 760 : 340)
    readonly property real natW: compact ? (notchMediaPopup.vert ? 290 : 480)
    : (notchMediaPopup.vert ? 400 : 780)

    // pages of frame/MxCard: 0 lyrics · 1 equalizer · 2 sound · 3 visualizer
    readonly property int pageCount: 4
    property int page: globalState.musicBarView === "lyrics" ? 0 : 1
    property int dir: 1
    function _remember() {
        if (page > 1) return;
        var v = page === 0 ? "lyrics" : "eq";
        if (globalState.musicBarView !== v) { globalState.musicBarView = v; savePrefs(); }
    }
    function step(d) { dir = d; page = (page + d + pageCount) % pageCount; _remember(); }
    function goTo(i) { if (i === page) return; dir = i > page ? 1 : -1; page = i; _remember(); }
    readonly property real bulgeW: natW * unifiedFrame.bulgeScale
    readonly property real scaledDepth: fullDepth * unifiedFrame.bulgeScale
    x: barEdges.bulgeRect.x
    width: barEdges.bulgeRect.width
    height: barEdges.bulgeRect.height
    opacity: isOpen ? 1 : 0
    Behavior on opacity { BulgeFade { opening: notchMediaPopup.isOpen } }
    visible: opacity > 0.01
    enabled: isOpen
    y: barEdges.bulgeRect.y
    z: 1000
    clip: true

    HoverHandler { id: notchMediaPopupHover }
    Connections {
        target: unifiedFrame
        function onIslandModeChanged() { globalState.notchMediaOpen = false; }
    }

    onIsOpenChanged: {
        if (isOpen) {
            unifiedFrame.setBulgeUnder(notchMediaPopup, notchMediaPopup.anchorItem, scaledDepth);
            rightPanelContent.mediaPanel.animPct = globalState.mediaPosition;
            rightPanelContent.mediaPanel.openEqAnimation();
            Qt.callLater(mxCard.replay);
        } else {
            unifiedFrame.setBulgeCentered(notchMediaPopup, 0);
        }
    }

    Item {
        width: notchMediaPopup.natW
        x: barEdges.bhVert ? (barEdges.bhAtLeft ? 0 : parent.width - width) : (parent.width - width) / 2
        height: notchMediaPopup.fullDepth
        scale: unifiedFrame.bulgeScale
        transformOrigin: barEdges.bulgeOrigin
        y: barEdges.bhVert ? (parent.height - height) / 2 : (barEdges.bhAtBottom ? parent.height - height : 0)

        MxCard {
            id: mxCard
            anchors.fill: parent
            anchors.margins: 8
            vert: notchMediaPopup.vert
            compact: notchMediaPopup.compact
            open: notchMediaPopup.isOpen
            page: notchMediaPopup.page
            dir: notchMediaPopup.dir
            onStep: (d) => notchMediaPopup.step(d)
            onJump: (i) => notchMediaPopup.goTo(i)
        }
    }
}
