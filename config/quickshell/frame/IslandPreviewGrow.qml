import QtQuick
import ".."
import "../ui"

// Island holding only the taskbar: the window preview opens inside it, growing to fit
Item {
    id: islandPreview
    visible: false
    readonly property bool taskbarOnly: {
        var l = globalState.barLayoutIsland.filter(function (k) { return globalState.barModules[k]; });
        return l.length === 1 && l[0] === "windows";
    }
    readonly property bool available: unifiedFrame.islandMode && taskbarOnly && !globalState.islandControlOpen && !globalState.islandSearchOpen
    readonly property var pop: frameRoot.windowPreviewPopup
    readonly property bool open: available && globalState.windowPreviewOpen && !!pop && pop.inIsland
    readonly property bool vert: unifiedFrame.barVertical
    readonly property real natW: pop ? pop.natBulgeW : 468
    readonly property real natD: pop ? pop.computedDepth : 300
    readonly property real along: vert ? natD : natW
    Spring {
        id: depthSpring
        target: islandPreview.open ? (islandPreview.vert ? islandPreview.natW : islandPreview.natD) : 0
        stiffness: unifiedFrame.bulgeStiffness
        dampingRatio: unifiedFrame.bulgeDamping
        eps: 0.1
    }
    readonly property real depth: Math.max(0, depthSpring.value)
    readonly property bool driving: available && (open || depth > 0.5)

    readonly property rect rect: {
        var base = unifiedFrame.topBaseH, W = frameRoot.width, H = frameRoot.height;
        if (vert) {
            var y = H / 2 - along / 2;
            return unifiedFrame.barAtLeft ? Qt.rect(base, y, depth, along) : Qt.rect(W - base - depth, y, depth, along);
        }
        var x = W / 2 - along / 2;
        return unifiedFrame.barAtBottom ? Qt.rect(x, H - base - depth, along, depth) : Qt.rect(x, base, along, depth);
    }
}
