import QtQuick
import Quickshell
import ".."
import "../ui"

// Bulge showing a control-center card from a bar module; the card exists only while open (~28 MB idle)
Item {
    id: cardBulge
    property string moduleKey: ""
    property string openFlag: ""
    property string closeKey: ""
    property Item trigger: null
    readonly property Item anchorItem: trigger || barModuleAnchor(moduleKey)
    readonly property bool vert: anchorItem ? !!anchorItem.vert : false
    readonly property bool isOpen: !!globalState[openFlag]
    && globalState.moduleOnBars(moduleKey) && !globalState.frameEffectivelyHidden
    property real natW: 300
    property real natDepth: 200
    // keeps the card open while the pointer is away (typing in a field)
    property bool holdOpen: false
    readonly property real bulgeW: natW * unifiedFrame.bulgeScale
    default property alias content: cardBody.data
    property Component cardComponent: null
    property int keepMs: 15000
    function replay() { if (cardLoader.item) cardLoader.item.replay(); }

    x: barEdges.bulgeRect.x
    width: barEdges.bulgeRect.width
    height: barEdges.bulgeRect.height
    opacity: isOpen ? 1 : 0
    Behavior on opacity { BulgeFade { opening: cardBulge.isOpen } }
    visible: opacity > 0.01
    enabled: isOpen
    y: barEdges.bulgeRect.y
    z: 1000
    clip: true

    function setOpen(v) { globalState[openFlag] = v; }
    function reposition() {
        if (isOpen) unifiedFrame.setBulgeUnder(cardBulge, cardBulge.anchorItem, natDepth * unifiedFrame.bulgeScale);
    }
    function show() {
        cardCloseTimer.stop();
        if (globalState.lockScreenActive) return;
        if (globalState[openFlag] && unifiedFrame.bulgeOwner !== cardBulge) setOpen(false);
        if (!globalState[openFlag]) { globalState.closeOthers(closeKey); setOpen(true); }
        else reposition();
    }
    function scheduleClose() { cardCloseTimer.restart(); }
    onIsOpenChanged: {
        if (isOpen) { reposition(); Qt.callLater(cardBulge.replay); }
        else {
            cardKeep.restart();
            cardCloseTimer.stop();
            if (unifiedFrame.bulgeOwner === cardBulge) unifiedFrame.setBulgeUnder(cardBulge, cardBulge.anchorItem, 0);
        }
    }
    onAnchorItemChanged: reposition()
    onHoldOpenChanged: if (!holdOpen && isOpen && !cardHover.hovered) scheduleClose()
    onNatWChanged: reposition()
    onNatDepthChanged: reposition()
    Connections {
        target: unifiedFrame
        function onBulgeOwnerChanged() {
            if (cardBulge.isOpen && unifiedFrame.bulgeOwner !== cardBulge) cardBulge.setOpen(false);
        }
        function onBulgeDepthChanged() {
            if (cardBulge.isOpen && unifiedFrame.bulgeOwner === cardBulge && unifiedFrame.bulgeDepth < 0.5)
            Qt.callLater(cardBulge.reposition);
        }
    }
    Connections {
        target: cardBulge.anchorItem
        ignoreUnknownSignals: true
        function onWidthChanged() { cardBulge.reposition(); }
        function onXChanged()     { cardBulge.reposition(); }
        function onHeightChanged() { if (barEdges.bhVert) cardBulge.reposition(); }
        function onYChanged()      { if (barEdges.bhVert) cardBulge.reposition(); }
    }
    Timer {
        id: cardCloseTimer
        interval: unifiedFrame.barHovered ? globalState.bulgeCloseDelay : 320; repeat: false
        onTriggered: {
            var a = cardBulge.anchorItem;
            if (!cardBulge.holdOpen && !cardHover.hovered && !(a && a.btnHover && a.btnHover.hovered)) cardBulge.setOpen(false);
        }
    }
    HoverHandler {
        id: cardHover
        onHoveredChanged: { if (hovered) cardCloseTimer.stop(); else cardBulge.scheduleClose(); }
    }

    Item {
        id: cardBody
        width: cardBulge.natW
        height: cardBulge.natDepth
        x: barEdges.bhVert ? (barEdges.bhAtLeft ? 0 : parent.width - width) : (parent.width - width) / 2
        y: barEdges.bhVert ? (parent.height - height) / 2 : (barEdges.bhAtBottom ? parent.height - height : 0)
        scale: unifiedFrame.bulgeScale
        transformOrigin: barEdges.bulgeOrigin
        Loader {
            id: cardLoader
            anchors.fill: parent
            anchors.margins: 8
            active: cardBulge.isOpen || cardKeep.running
            sourceComponent: cardBulge.cardComponent
            onLoaded: if (cardBulge.isOpen) Qt.callLater(cardBulge.replay)
            onActiveChanged: if (!active) gcTimer.restart()
        }
    }
    Timer { id: cardKeep; interval: cardBulge.keepMs }
}
