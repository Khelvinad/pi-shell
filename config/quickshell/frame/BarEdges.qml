import QtQuick

// Screen edge ↔ frame side mapping, edge thickness and which bar hosts the bulge
QtObject {
    id: barEdges
    readonly property string primary: globalState.topBarPosition
    readonly property bool primaryVert: primary === "left" || primary === "right"
    readonly property string oppEdge: ({ top: "bottom", bottom: "top", left: "right", right: "left" })[primary]
    readonly property string fLeftEdge:  primaryVert ? "top" : "left"
    readonly property string fRightEdge: primaryVert ? "bottom" : "right"

    function extraSize(edge) {
        var b = globalState.extraBarAt(edge);
        return b ? b.size : 0;
    }
    function liveSize(edge) {
        if (edge === primary) return unifiedFrame.topBaseH * unifiedFrame.islandAutoHideRevealFactor;
        var bar = frameRoot.extraBarsLayer ? frameRoot.extraBarsLayer.barFor(edge) : null;
        return extraSize(edge) * (bar ? bar.reveal : 1);
    }
    readonly property real oppBaseH:   liveSize(oppEdge)
    readonly property real leftBaseW:  liveSize(fLeftEdge)
    readonly property real rightBaseW: liveSize(fRightEdge)
    readonly property bool revealMoving: frameRoot.extraBarsLayer ? frameRoot.extraBarsLayer.revealMoving : false

    function autoHides(edge) {
        if (edge === primary) return globalState.islandAutoHideActive;
        var b = globalState.extraBarAt(edge);
        return !!(b && b.autoHide) && !globalState.desktopEditMode;
    }
    function sensorHover(edge, hovered) {
        if (edge === primary) globalState.islandAutoHideSetHover(hovered, "sensor");
        else if (frameRoot.extraBarsLayer) frameRoot.extraBarsLayer.barFor(edge).setSensor(hovered);
    }
    // follows FramePath: host and opposite sides span the screen, the others stop at their strips
    function cornerInset(edge, neighbor) {
        if (globalState.barEdgeFree(neighbor) || globalState.barIsPills(neighbor)) return 0;
        if (neighbor === primary) return unifiedFrame.islandMode ? 0 : liveSize(neighbor);
        return neighbor === oppEdge ? liveSize(neighbor) : 0;
    }

    function edgeSize(edge) { return edge === primary ? unifiedFrame.topBaseH : extraSize(edge); }
    function frameSide(edge) {
        if (edge === primary) return unifiedFrame.barAtBottom ? "bottom" : "top";
        if (edge === oppEdge) return unifiedFrame.barAtBottom ? "top" : "bottom";
        return edge === fLeftEdge ? "left" : "right";
    }
    function isVert(edge) { return edge === "left" || edge === "right"; }

    function hostOf(item) {
        for (var it = item; it; it = it.parent)
            if (it.extraBarEdge !== undefined && it.extraBarEdge !== "") return it.extraBarEdge;
        return "";
    }

    property string bulgeHost: ""
    property string anchorHost: ""
    readonly property string bulgeEdge: (bulgeHost !== "" && extraSize(bulgeHost) > 0) ? bulgeHost : primary
    readonly property string bulgeSide: frameSide(bulgeEdge)
    readonly property bool bhVert: isVert(bulgeEdge)
    readonly property bool bhAtLeft: bulgeEdge === "left"
    readonly property bool bhAtBottom: bulgeEdge === "bottom"
    readonly property int bulgeOrigin: bhVert ? (bhAtLeft ? Item.Left : Item.Right) : (bhAtBottom ? Item.Bottom : Item.Top)

    function anchor(item) {
        anchorHost = hostOf(item);
        var p = item.mapToItem(frameShape, item.width / 2, item.height / 2);
        var s = frameSide(anchorHost !== "" ? anchorHost : primary);
        return (s === "left" || s === "right") ? p.y : p.x;
    }

    function claim(host) {
        if (host === bulgeHost) return;
        var jump = unifiedFrame.bulgeDepth >= 0.5;
        bulgeHost = host;
        if (jump) unifiedFrame.snapBulgeClosed();
    }

    function sideOpenStart() { return unifiedFrame.topIslandOn || unifiedFrame.frameTopH < 0.5; }
    function sideOpenEnd() { return unifiedFrame.bottomIslandOn || unifiedFrame.frameBottomH < 0.5; }
    function poles(side) {
        var u = unifiedFrame;
        var top = u.topIslandOn ? 0 : u.frameTopH, bot = frameShape.height - (u.bottomIslandOn ? 0 : u.frameBottomH);
        if (side === "left")  return { l: top + u.topLeftOuterR,  r: bot - u.bottomLeftOuterR };
        if (side === "right") return { l: top + u.topRightOuterR, r: bot - u.bottomRightOuterR };
        if (side === "bottom") return { l: u.bottomNotchLeftX, r: u.bottomNotchRightX };
        return { l: u.topNotchLeftX, r: u.topNotchRightX };
    }

    // pills bars: islands sit one module gap past the pills, with corners close to the pill radius
    function _pillGeom(edge) {
        var s = edgeSize(edge), k = globalState.barContentScale(Math.max(globalState.barSizeMin, s));
        var t = globalState.pillThickU(s);
        return { k: k, t: t, m: (s / k - t) / 2 };
    }
    function isleOffset(edge) { var g = _pillGeom(edge); return (globalState.barModuleGap - g.m) * g.k; }
    function isleRadius(edge) { var g = _pillGeom(edge); return g.t * g.k / 2 * 0.9; }
    readonly property real isleOff: globalState.barIsPills(bulgeEdge) ? isleOffset(bulgeEdge) : 0

    readonly property rect bulgeRect: {
        var u = unifiedFrame, a = u.bulgeLeftX, w = Math.max(0, u.bulgeRightX - u.bulgeLeftX), d = u.bulgeDepth;
        var fw = frameShape.width, fh = frameShape.height, s = bulgeSide, r, o = isleOff;
        if (u.morphActive) {
            // inside the grown island, under its module row, centred and clipped to its width
            var base = u.topBaseH * u.islandAutoHideRevealFactor;
            var aw = Math.min(w, Math.max(0, u.islandNotchRightX - u.islandNotchLeftX - 2 * u.bulgeEdgeMargin));
            r = s === "bottom" ? Qt.rect(fw / 2 - aw / 2, fh - base - d, aw, d) : Qt.rect(fw / 2 - aw / 2, base, aw, d);
        }
        else if (s === "top") r = Qt.rect(a, u.frameTopH + o, w, d);
        else if (s === "bottom") r = Qt.rect(a, fh - u.frameBottomH - d - o, w, d);
        else if (s === "left") r = Qt.rect(u.leftW + o, a, d, w);
        else r = Qt.rect(fw - u.rightW - d - o, a, d, w);
        if (u.barAtLeft) return Qt.rect(r.y, r.x, r.height, r.width);
        if (u.barAtRight) return Qt.rect(frameRoot.width - r.y - r.height, r.x, r.height, r.width);
        return r;
    }
}
