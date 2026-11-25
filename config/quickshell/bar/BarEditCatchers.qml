import QtQuick
import ".."

// Bar edit input catchers: whole screen during a drag, plus grip strips past each bar's inner edge
Item {
    id: catchers
    anchors.fill: parent
    property bool held: false
    readonly property real gripOut: 10
    readonly property bool live: globalState.desktopEditMode && !globalState.frameEffectivelyHidden
    readonly property Item dragItem: live && held ? fullCatch : null
    Binding { target: globalState; property: "barEditHeld"; value: catchers.live && catchers.held }

    function gripFor(edge) {
        var s = barEdges.edgeSize(edge);
        if (!live || held || s <= 0) return null;
        return edge === "top" ? gripTop : edge === "bottom" ? gripBottom : edge === "left" ? gripLeft : gripRight;
    }
    function sz(edge) { return barEdges.edgeSize(edge); }

    Item { id: fullCatch; anchors.fill: parent }
    Item { id: gripTop;    x: 0; width: parent.width; y: catchers.sz("top"); height: catchers.gripOut }
    Item { id: gripBottom; x: 0; width: parent.width; y: parent.height - catchers.sz("bottom") - catchers.gripOut; height: catchers.gripOut }
    Item { id: gripLeft;   y: 0; height: parent.height; x: catchers.sz("left"); width: catchers.gripOut }
    Item { id: gripRight;  y: 0; height: parent.height; x: parent.width - catchers.sz("right") - catchers.gripOut; width: catchers.gripOut }
}
