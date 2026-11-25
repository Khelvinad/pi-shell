import QtQuick
import Quickshell
import ".."
import "../ui"
import "BarEditLogic.js" as Logic

// Bar edit mode: click a bar to edit it, drag it to a free edge, drag modules between bars and zones
Item {
    id: barEditOverlay
    anchors.fill: parent
    z: 2000
    visible: globalState.desktopEditMode

    readonly property var barLayout: topBarContent.barLayout
    property var bars: []
    property var rects: []
    property var rectItems: []
    property string dragBar: ""
    property var caret: null
    property var zoneRects: []

    function _map(it) { return it.mapToItem(barEditOverlay, Qt.rect(0, 0, it.width, it.height)); }
    function _span(g, vert) {
        var r = _map(g);
        return vert ? { x0: r.y, x1: r.y + r.height, empty: g.height < 1 } : { x0: r.x, x1: r.x + r.width, empty: g.width < 1 };
    }
    function _primaryBar() {
        var t = topBarContent, v = t.vBarStrip, vert = unifiedFrame.barVertical, isl = unifiedFrame.islandMode;
        var groups = isl ? [vert ? v.barVGroupIsland : t.barGroupLeft]
            : (vert ? [v.barVGroupLeft, v.barVGroupCenter, v.barVGroupRight] : [t.barGroupLeft, t.barGroupCenter, t.barGroupRight]);
        return { bar: "", vert: vert, zones: isl ? ["island"] : ["left", "center", "right"], groups: groups,
                 rect: _map(vert ? v : t.mainRowSlot) };
    }
    function _extraBar(b) {
        return { bar: b.edge, vert: b.vert, zones: ["start", "center", "end"],
                 groups: [b.groupFor("start"), b.groupFor("center"), b.groupFor("end")], rect: _map(b) };
    }
    function _zonesOf(b) {
        var r = b.rect, a0 = b.vert ? r.y : r.x, a1 = b.vert ? r.y + r.height : r.x + r.width;
        if (b.zones.length === 1) return [{ zone: b.zones[0], a0: a0, a1: a1 }];
        var spans = b.groups.map(function (g) { return barEditOverlay._span(g, b.vert); });
        var bd = Logic.zoneBounds(a0, a1, spans, 28);
        return [{ zone: b.zones[0], a0: a0, a1: bd[0] }, { zone: b.zones[1], a0: bd[0], a1: bd[1] }, { zone: b.zones[2], a0: bd[1], a1: a1 }];
    }

    function refresh() {
        var bl = [_primaryBar()], zr = [];
        extraBarsLayer.bars.forEach(function (b) { if (b.active) bl.push(barEditOverlay._extraBar(b)); });
        bl.forEach(function (b) {
            b.zoneList = barEditOverlay._zonesOf(b);
            if (b.zones.length > 1) b.zoneList.forEach(function (z) { zr.push({ bar: b.bar, zone: z.zone, r: Logic.zoneRect(b, z) }); });
        });
        var out = [], its = [], keys = globalState.barModuleKeys;
        function add(key, bar, it) {
            if (!it || !it.visible || it.width <= 0 || !it.parent || !it.parent.visible) return;
            var r = barEditOverlay._map(it), v = barEdges.isVert(bar !== "" ? bar : unifiedFrame.barEdge);
            out.push({ key: key, bar: bar, x: r.x, y: r.y, w: r.width, h: r.height, a: v ? r.y : r.x, al: v ? r.height : r.width });
            its.push(it);
        }
        for (var i = 0; i < keys.length; i++) add(keys[i], "", barLayout.itemsFor(keys[i])[0]);
        extraBarsLayer.bars.forEach(function (b) {
            if (b.active) b.moduleItems().forEach(function (m) { add(m.key, b.edge, m.item); });
        });
        var sig = JSON.stringify([bl.map(function (b) { return [b.bar, b.rect, b.zoneList]; }), zr, out]);
        if (sig === _refreshSig) return;
        _refreshSig = sig;
        bars = bl; zoneRects = zr; rectItems = its; rects = out;
    }
    property string _refreshSig: ""
    function refreshSoon() { if (visible) refreshTimer.restart(); }
    Timer {
        id: refreshTimer
        interval: 16
        onTriggered: barEditOverlay.refresh()
    }
    Timer {
        interval: barEditOverlay.dragKey !== "" ? 40 : 500
        repeat: true
        running: barEditOverlay.visible
        triggeredOnStart: true
        onTriggered: barEditOverlay.refresh()
    }
    Connections {
        target: globalState
        function onExtraBarsChanged() { barEditOverlay.refreshSoon(); }
        function onBarSizeChanged() { barEditOverlay.refreshSoon(); }
        function onTopBarPositionChanged() { barEditOverlay.refreshSoon(); }
        function onShellModeChanged() { barEditOverlay.refreshSoon(); }
        function onBarModulesChanged() { barEditOverlay.refreshSoon(); }
    }

    function rectAt(mx, my) {
        for (var i = 0; i < rects.length; i++) {
            var r = rects[i];
            if (mx >= r.x - 3 && mx <= r.x + r.w + 3 && my >= r.y - 6 && my <= r.y + r.h + 6) return r;
        }
        return null;
    }
    function barAt(mx, my) {
        var best = null, bestD = 1e9;
        bars.forEach(function (b) {
            var r = b.rect, dx = Math.max(r.x - mx, 0, mx - r.x - r.width), dy = Math.max(r.y - my, 0, my - r.y - r.height);
            var d = Math.sqrt(dx * dx + dy * dy);
            if (d < bestD) { bestD = d; best = b; }
        });
        return best;
    }

    property string dragKey: ""
    property string hoverKey: ""
    property string hoverBar: ""
    property string hoverBarOfKey: ""
    property string resizeEdge: ""
    property string hoverResizeEdge: ""
    property real resizeStart: 0
    property point resizeFrom: Qt.point(0, 0)
    property bool removeHot: false
    function removeBadgeHit(mx, my) { return Logic.badgeHit(rects, hoverKey, hoverBarOfKey, mx, my, 0); }
    function configBadgeHit(mx, my) {
        return globalState.configurableModules.indexOf(hoverKey) !== -1 && Logic.badgeHit(rects, hoverKey, hoverBarOfKey, mx, my, -22);
    }
    property bool configHot: false
    property real grabOffX: 0
    property real grabOffY: 0
    property real dragX: 0
    property real dragY: 0
    property var dragRect: null
    property var baseState: null
    property var dropTarget: null
    property var tent: null
    property string _lastSig: ""

    function computeDrop(mx, my) {
        var b = barAt(mx, my);
        if (!b) return;
        if (b.bar !== dragBar && Logic.barHas(baseState, b.bar, dragKey)) return;
        var a = b.vert ? my : mx, zone = b.zoneList[b.zoneList.length - 1].zone;
        for (var i = 0; i < b.zoneList.length; i++) if (a < b.zoneList[i].a1) { zone = b.zoneList[i].zone; break; }
        var list = Logic.listFor(baseState, b.bar, zone);
        var cands = rects.filter(function (r) { return r.bar === b.bar && !(r.key === dragKey && r.bar === dragBar) && list.indexOf(r.key) !== -1; });
        cands.sort(function (p, q) { return p.a - q.a; });
        var before = "";
        for (var j = 0; j < cands.length; j++) if (cands[j].a + cands[j].al / 2 > a) { before = cands[j].key; break; }
        var sig = b.bar + "|" + zone + "|" + before;
        if (sig === _lastSig) return;
        _lastSig = sig;
        dropTarget = { bar: b.bar, zone: zone, before: before };
        tent = Logic.tentative(baseState, dragKey, dragBar, dropTarget, unifiedFrame.islandMode);
        var live = dragBar === "" && b.bar === "";
        barLayout.applyArraysAnimated(live ? tent : baseState);
        caret = live ? null : Logic.caretRect(b, zone, cands, before);
    }
    function beginDrag(r, px, py) {
        dragRect = r;
        grabOffX = px - r.x;
        grabOffY = py - r.y;
        dragX = px;
        dragY = py;
        baseState = barLayout.currentState();
        barEditGhost.sourceItem = rectItems[rects.indexOf(r)] || null;
        dragBar = r.bar;
        dragKey = r.key;
        computeDrop(px, py);
    }
    function endDrag(commit) {
        if (commit && tent) commitBarModules(tent);
        else barLayout.applyBarLayout();
        dragKey = "";
        dragBar = "";
        caret = null;
        dropTarget = null; tent = null; dragRect = null; baseState = null;
        _lastSig = "";
        barEditGhost.sourceItem = null;
    }

    readonly property string editEdge: globalState.barEditEdge
    readonly property string barIdOfEdit: editEdge === globalState.topBarPosition ? "" : editEdge
    function barEdgeOf(b) { return b.bar === "" ? globalState.topBarPosition : b.bar; }
    function barUnder(mx, my) {
        for (var i = 0; i < bars.length; i++) {
            var r = bars[i].rect;
            if (mx >= r.x - 8 && mx <= r.x + r.width + 8 && my >= r.y - 8 && my <= r.y + r.height + 8) return bars[i];
        }
        return null;
    }
    function moveTargetAt(mx, my) {
        return Logic.moveTarget(globalState.barMoveFrom, { top: my, bottom: height - my, left: mx, right: width - mx }, globalState.barEdgeKeys, function (e) { return globalState.barEdgeFree(e); });
    }
    function finishMove(commit) {
        var from = globalState.barMoveFrom, to = globalState.barMoveTarget;
        globalState.barMoveFrom = "";
        globalState.barMoveTarget = "";
        if (commit && to !== "") { moveBar(from, to); globalState.barEditEdge = to; }
        else if (from !== "") globalState.barEditEdge = from;
    }
    function selectAt(mx, my) {
        var b = barAt(mx, my);
        if (b) globalState.barEditEdge = barEdgeOf(b);
    }
    Connections {
        target: globalState
        function onDesktopEditModeChanged() {
            globalState.barEditEdge = "";
            globalState.editExplorer = "";
            globalState.editDesktopConfigOpen = false;
            globalState.taskbarConfigOpen = false;
            globalState.wifiConfigOpen = false;
            globalState.barPickPosition = false;
        }
    }

    BarEditHighlight { anchors.fill: parent }

    ShaderEffectSource {
        id: barEditGhost
        visible: barEditOverlay.dragKey !== ""
        live: true
        hideSource: barEditOverlay.dragKey !== ""
        width: barEditOverlay.dragRect ? barEditOverlay.dragRect.w : 0
        height: barEditOverlay.dragRect ? barEditOverlay.dragRect.h : 0
        x: barEditOverlay.dragX - barEditOverlay.grabOffX
        y: barEditOverlay.dragY - barEditOverlay.grabOffY
        opacity: 0.9
        scale: 1.08
    }

    BarEditCatchers { id: barEditCatchers; held: barEditMouse.pressed }
    property alias catchers: barEditCatchers

    BarEditMouse { id: barEditMouse; anchors.fill: parent }
}
