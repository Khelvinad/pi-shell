import QtQuick
import ".."
import "WidgetLayout.js" as WL

// Bridge between desktop widgets and WidgetLayout.js: free area beside the bars, other widgets, live guides
Item {
    id: placement
    visible: false
    readonly property real margin: desktopWidgetLayer.widgetGap
    readonly property real threshold: 20
    readonly property real minSize: 110
    property var guides: []

    function area() {
        var e = unifiedFrame.barEdges;
        function ins(s) { return (e.autoHides(s) ? 0 : e.edgeSize(s)) + placement.margin; }
        return WL.area(desktopWidgetLayer.width, desktopWidgetLayer.height, { top: ins("top"), bottom: ins("bottom"), left: ins("left"), right: ins("right") });
    }
    function others(exclude) {
        return desktopWidgetLayer.otherGridWidgets(exclude).map(function (gw) {
            return { x: gw.item.x, y: gw.item.y, w: gw.item.width, h: gw.item.height };
        });
    }
    function move(item, x, y) {
        var r = WL.snapMove({ x: x, y: y, w: item.width, h: item.height }, others(item), area(), threshold);
        guides = r.guides;
        return r;
    }
    function place(item, x, y) {
        guides = [];
        return WL.resolveOverlap({ x: x, y: y, w: item.width, h: item.height }, others(item), area());
    }
    function resize(item, rect, mode, aspect) {
        var r = WL.snapResize(rect, mode, others(item), area(), threshold, minSize, aspect);
        guides = r.guides;
        return r;
    }
    function clamp(item, x, y) {
        var a = area();
        return { x: Math.max(a.l, Math.min(Math.max(a.l, a.r - item.width), x)), y: Math.max(a.t, Math.min(Math.max(a.t, a.b - item.height), y)) };
    }
    function clear() { guides = []; }
}
