import QtQuick
import ".."

// Bar edit pointer handling: select, resize by the inner edge, drag bars or modules, remove modules
MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    readonly property string sizeEdge: barEditOverlay.resizeEdge !== "" ? barEditOverlay.resizeEdge : barEditOverlay.hoverResizeEdge
    cursorShape: sizeEdge !== "" ? (sizeEdge === "left" || sizeEdge === "right" ? Qt.SizeHorCursor : Qt.SizeVerCursor)
    : barEditOverlay.dragKey !== "" ? Qt.ClosedHandCursor
    : globalState.barMoveFrom !== "" ? Qt.SizeAllCursor
    : (barEditOverlay.hoverKey !== "" ? Qt.OpenHandCursor : (barEditOverlay.hoverBar !== "" ? Qt.SizeAllCursor : Qt.ArrowCursor))
    function resizeEdgeAt(mx, my) {
        var edges = globalState.barEdgeKeys;
        for (var i = 0; i < edges.length; i++) {
            var e = edges[i], s = barEdges.edgeSize(e);
            if (s <= 0) continue;
            var d = e === "top" ? s - my : e === "bottom" ? my - (barEditOverlay.height - s) : e === "left" ? s - mx : mx - (barEditOverlay.width - s);
            if (d >= -barEditCatchers.gripOut && d <= 8) return e;
        }
        return "";
    }
    function beginResize(edge, mx, my) {
        barEditOverlay.resizeEdge = edge;
        barEditOverlay.resizeStart = barSizeAt(edge);
        barEditOverlay.resizeFrom = Qt.point(mx, my);
        globalState.barResizing = true;
        globalState.barEditEdge = edge;
    }
    function updateResize(mx, my) {
        var e = barEditOverlay.resizeEdge, dx = mx - barEditOverlay.resizeFrom.x, dy = my - barEditOverlay.resizeFrom.y;
        var d = e === "top" ? dy : e === "bottom" ? -dy : e === "left" ? dx : -dx;
        setBarSize(e, barEditOverlay.resizeStart + d, false);
    }
    function endResize() {
        if (barEditOverlay.resizeEdge === "") return;
        globalState.barResizing = false;
        setBarSize(barEditOverlay.resizeEdge, barSizeAt(barEditOverlay.resizeEdge), true);
        barEditOverlay.resizeEdge = "";
    }
    property point pressAt: Qt.point(0, 0)
    property var pressRect: null
    property var pressBar: null
    // a ✕/⚙ badge press is handled on press: its release must not select the bar (closeOthers would close it)
    property bool badgePress: false
    onPressed: (m) => {
        badgePress = false;
        if (barEditOverlay.configBadgeHit(m.x, m.y)) {
            globalState.editDesktopConfigOpen = false;
            globalState.barEditEdge = "";
            var wifiCfg = barEditOverlay.hoverKey === "wifi";
            globalState.taskbarConfigOpen = !wifiCfg;
            globalState.wifiConfigOpen = wifiCfg;
            pressRect = null; pressBar = null;
            badgePress = true;
            return;
        }
        if (barEditOverlay.removeBadgeHit(m.x, m.y)) {
            removeBarModule(barEditOverlay.hoverKey, barEditOverlay.hoverBarOfKey === "" ? globalState.topBarPosition : barEditOverlay.hoverBarOfKey);
            barEditOverlay.hoverKey = "";
            barEditOverlay.removeHot = false;
            pressRect = null; pressBar = null;
            badgePress = true;
            return;
        }
        var re = resizeEdgeAt(m.x, m.y);
        if (re !== "" && !barEditOverlay.rectAt(m.x, m.y)) {
            beginResize(re, m.x, m.y);
            pressRect = null; pressBar = null;
            return;
        }
        barEditOverlay.refresh();
        pressAt = Qt.point(m.x, m.y);
        pressRect = barEditOverlay.rectAt(m.x, m.y);
        pressBar = pressRect ? null : barEditOverlay.barUnder(m.x, m.y);
    }
    onPositionChanged: (m) => {
        if (barEditOverlay.resizeEdge !== "") {
            updateResize(m.x, m.y);
        } else if (barEditOverlay.dragKey !== "") {
            barEditOverlay.dragX = m.x;
            barEditOverlay.dragY = m.y;
            barEditOverlay.computeDrop(m.x, m.y);
        } else if (globalState.barMoveFrom !== "") {
            globalState.barMoveTarget = barEditOverlay.moveTargetAt(m.x, m.y);
        } else if (pressed && (pressRect || pressBar) && Math.abs(m.x - pressAt.x) + Math.abs(m.y - pressAt.y) > 6) {
            if (pressRect) barEditOverlay.beginDrag(pressRect, pressAt.x, pressAt.y);
            else {
                globalState.barPickPosition = false;
                globalState.barMoveFrom = barEditOverlay.barEdgeOf(pressBar);
                globalState.barMoveTarget = barEditOverlay.moveTargetAt(m.x, m.y);
            }
        } else {
            barEditOverlay.removeHot = barEditOverlay.removeBadgeHit(m.x, m.y);
            barEditOverlay.configHot = barEditOverlay.configBadgeHit(m.x, m.y);
            if (barEditOverlay.removeHot || barEditOverlay.configHot) return;
            var r = barEditOverlay.rectAt(m.x, m.y);
            barEditOverlay.hoverResizeEdge = r ? "" : resizeEdgeAt(m.x, m.y);
            barEditOverlay.hoverKey = r ? r.key : "";
            barEditOverlay.hoverBarOfKey = r ? r.bar : "";
            var hb = barEditOverlay.barUnder(m.x, m.y);
            barEditOverlay.hoverBar = hb ? barEditOverlay.barEdgeOf(hb) : "";
        }
    }
    onExited: { barEditOverlay.hoverKey = ""; barEditOverlay.hoverBar = ""; barEditOverlay.hoverResizeEdge = ""; }
    onReleased: (m) => {
        pressRect = null;
        pressBar = null;
        if (badgePress) { badgePress = false; return; }
        if (barEditOverlay.resizeEdge !== "") { endResize(); return; }
        if (globalState.barMoveFrom !== "") { barEditOverlay.finishMove(true); return; }
        if (barEditOverlay.dragKey === "") { barEditOverlay.selectAt(m.x, m.y); return; }
        barEditOverlay.computeDrop(m.x, m.y);
        var t = barEditOverlay.dropTarget;
        barEditOverlay.endDrag(true);
        if (t) globalState.barEditEdge = t.bar === "" ? globalState.topBarPosition : t.bar;
    }
    onCanceled: {
        badgePress = false;
        endResize();
        if (globalState.barMoveFrom !== "") barEditOverlay.finishMove(false);
        if (barEditOverlay.dragKey !== "") barEditOverlay.endDrag(false);
    }
}
