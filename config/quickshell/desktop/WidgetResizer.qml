import QtQuick
import ".."
import "WidgetTypes.js" as WT

// Shared widget resize (edit-mode corners and the resize overlay): smart snapping for free size or scale
Item {
    id: resizer
    visible: false
    readonly property var placement: desktopWidgetLayer.placement

    function apply(type, item, isRight, isBottom, start, dx, dy, only) {
        var ax = only !== "v", ay = only !== "h";
        var mode = { right: ax && isRight, left: ax && !isRight, bottom: ay && isBottom, top: ay && !isBottom };
        var wProp = WT.prop(type, "W"), hProp = WT.prop(type, "H"), sProp = WT.prop(type, "Scale");
        var xProp = WT.prop(type, "X"), yProp = WT.prop(type, "Y");
        if (wProp !== "") {
            var raw = { x: isRight ? start.x : start.x + dx, y: isBottom ? start.y : start.y + dy,
                        w: start.w + (isRight ? dx : -dx), h: start.h + (isBottom ? dy : -dy) };
            var r = placement.resize(item, raw, mode, 0);
            globalState[wProp] = r.w;
            globalState[hProp] = r.h;
            if (!isRight) globalState[xProp] = r.x;
            if (!isBottom) globalState[yProp] = r.y;
        } else if (sProp !== "") {
            var aspect = start.w / Math.max(1, start.h);
            var grow = (isRight ? 1 : -1) * dx + (isBottom ? 1 : -1) * dy;
            var w = Math.max(40, start.w + (ax && ay ? grow / 2 : (ax ? grow : grow * aspect)));
            var rawS = { x: isRight ? start.x : start.x + start.w - w, y: start.y, w: w, h: w / aspect };
            if (!isBottom) rawS.y = start.y + start.h - rawS.h;
            var rs = placement.resize(item, rawS, mode, aspect);
            var cell = desktopWidgetLayer.gridCell, baseW = item.baseW !== undefined ? item.baseW : 220;
            var baseH = item.baseH !== undefined ? item.baseH : 220;
            var targetW = Math.max(cell, Math.round(rs.w / cell) * cell);
            var sc = Math.max(0.5, Math.min(3, (targetW - 1) / baseW));
            var newW = Math.ceil(baseW * sc / cell) * cell, newH = Math.ceil(baseH * sc / cell) * cell;
            if (Math.abs(newW - rs.w) > 1) placement.clear();
            globalState[sProp] = sc;
            if (!isRight) globalState[xProp] = Math.round(start.x + start.w - newW);
            if (!isBottom) globalState[yProp] = Math.round(start.y + start.h - newH);
        }
    }

    function finish(type, item) {
        placement.clear();
        var xProp = WT.prop(type, "X"), yProp = WT.prop(type, "Y");
        var p = placement.place(item, globalState[xProp], globalState[yProp]);
        globalState[xProp] = Math.round(p.x);
        globalState[yProp] = Math.round(p.y);
        desktopWidgetLayer.keepWidgetsOnScreen();
        savePrefs();
    }
}
