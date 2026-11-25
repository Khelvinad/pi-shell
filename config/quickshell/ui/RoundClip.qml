import QtQuick
import "CrispScale.js" as Crisp

// Rounds the corners of a scrolling viewport where content is cut, matching the leaving card's radius
QtObject {
    id: rc
    property Item target: null
    property bool enabled: true
    // Fixed radius for every cut edge (skips the per-row lookup); < 0 = automatic
    property real radius: -1
    // Smallest rounding used when nothing rounded is found
    property real minRadius: (typeof m3 !== "undefined" && m3) ? m3.cPanel(12) : 12
    // Radius of a row/card leaving the viewport through `edge` (top/bottom/left/right); <= 0 = look inside it
    property var itemRadius: function (it, edge) { return (typeof it.radius === "number") ? it.radius : 0; }

    readonly property Item flick: !target ? null : (target.contentItem && target.contentItem.contentY !== undefined && target.contentY === undefined ? target.contentItem : target)
    // Edges with content past them; refreshed via Qt.callLater, a direct binding looped
    property bool cutTop: false
    property bool cutBottom: false
    property bool cutLeft: false
    property bool cutRight: false
    function _refreshCuts() {
        var f = rc.flick;
        rc.cutTop = !!f && f.contentY > f.originY + 0.5;
        rc.cutBottom = !!f && f.contentY + f.height < f.originY + f.contentHeight - 0.5;
        rc.cutLeft = !!f && f.contentX > f.originX + 0.5;
        rc.cutRight = !!f && f.contentX + f.width < f.originX + f.contentWidth - 0.5;
    }
    function _queue() { Qt.callLater(rc._refreshCuts); }
    property Connections _watch: Connections {
        target: rc.flick
        ignoreUnknownSignals: true
        function onContentYChanged() { rc._queue(); }
        function onContentXChanged() { rc._queue(); }
        function onContentHeightChanged() { rc._queue(); }
        function onContentWidthChanged() { rc._queue(); }
        function onOriginYChanged() { rc._queue(); }
        function onOriginXChanged() { rc._queue(); }
        function onHeightChanged() { rc._queue(); }
        function onWidthChanged() { rc._queue(); }
    }
    onFlickChanged: _queue()
    readonly property bool active: enabled && !!target && target.visible && target.width > 0 && target.height > 0
        && (cutTop || cutBottom || cutLeft || cutRight)

    // tl, tr, br, bl
    readonly property vector4d radii: active ? _calc(flick.contentY, flick.contentX, target.width, target.height) : Qt.vector4d(0, 0, 0, 0)

    function _radiusOf(it, edge) {
        var r = rc.itemRadius(it, edge);
        return (typeof r === "number" && r > 0) ? Math.min(r, it.height / 2, it.width / 2) : 0;
    }
    // Row/card crossing one edge of the viewport, searched depth-first through layouts
    function _crossing(host, edge, depth) {
        if (!host || depth > 5) return 0;
        var kids = host.children;
        for (var i = 0; i < kids.length; i++) {
            var it = kids[i];
            if (!it || !it.visible || it.width <= 0 || it.height <= 0 || it.opacity <= 0) continue;
            var p = it.mapToItem(rc.target, 0, 0);
            var hit = edge === "top"    ? (p.y < 0.5 && p.y + it.height > 0.5)
                    : edge === "bottom" ? (p.y < rc.target.height - 0.5 && p.y + it.height > rc.target.height - 0.5)
                    : edge === "left"   ? (p.x < 0.5 && p.x + it.width > 0.5)
                    :                     (p.x < rc.target.width - 0.5 && p.x + it.width > rc.target.width - 0.5);
            if (!hit) continue;
            var r = _radiusOf(it, edge);
            if (r > 0) return r;
            var inner = _crossing(it, edge, depth + 1);
            if (inner > 0) return inner;
        }
        return 0;
    }
    // Concentric with the nearest rounded ancestor that contains the viewport
    function _fallback(corner) {
        if (rc.radius >= 0) return rc.radius;
        for (var a = rc.target.parent; a; a = a.parent) {
            if (typeof a.radius !== "number" || a.radius <= 0) continue;
            if (a.width < rc.target.width - 1 || a.height < rc.target.height - 1) continue;
            var p = rc.target.mapToItem(a, 0, 0);
            var l = p.x, t = p.y, r = a.width - p.x - rc.target.width, b = a.height - p.y - rc.target.height;
            var inset = corner === "tl" ? Math.max(l, t) : corner === "tr" ? Math.max(r, t) : corner === "br" ? Math.max(r, b) : Math.max(l, b);
            return Math.max(rc.minRadius, a.radius - Math.max(0, inset));
        }
        return rc.minRadius;
    }
    function _edge(edge, corner) {
        if (rc.radius >= 0) return rc.radius;
        var r = _crossing(rc.flick.contentItem, edge, 0);
        return r > 0 ? r : _fallback(corner);
    }
    function _calc(cy, cx, w, h) {
        var top = cutTop ? _edge("top", "tl") : 0, bottom = cutBottom ? _edge("bottom", "bl") : 0;
        var left = cutLeft ? _edge("left", "tl") : 0, right = cutRight ? _edge("right", "tr") : 0;
        return Qt.vector4d(Math.max(top, left), Math.max(top, right), Math.max(bottom, right), Math.max(bottom, left));
    }

    property Component _fx: Component {
        ShaderEffect {
            property var source
            property vector2d size: Qt.vector2d(width, height)
            property vector4d radii: rc.radii
            fragmentShader: Qt.resolvedUrl("shaders/roundclip.frag.qsb")
        }
    }
    // texture at the real on-screen resolution, or text blurs inside a scaled bulge/bar
    property real crisp: 1
    onActiveChanged: if (active && target) crisp = Crisp.of(target)
    function _apply() {
        if (!rc.target) return;
        rc.target.layer.effect = rc._fx;
        rc.target.layer.textureSize = Qt.binding(function () {
            return Qt.size(Math.ceil(rc.target.width * rc.crisp), Math.ceil(rc.target.height * rc.crisp));
        });
        rc.target.layer.enabled = Qt.binding(function () { return rc.active; });
    }
    onTargetChanged: { _apply(); _queue(); }
    Component.onCompleted: { _apply(); _queue(); }
}
