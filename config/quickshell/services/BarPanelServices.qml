import QtQuick
import "../bar/BarEditLogic.js" as BarLogic

// Bars on up to four screen edges, all equal to the user: add, move, resize, restyle, remove and their modules
TaskbarServices {
    readonly property var barOppositeEdge: ({ top: "bottom", bottom: "top", left: "right", right: "left" })

    function _cloneBars() {
        return globalState.extraBars.map(function (b) {
            return { edge: b.edge, size: b.size, autoHide: !!b.autoHide, style: b.style === "pills" ? "pills" : "full", start: b.start.slice(), center: b.center.slice(), end: b.end.slice() };
        });
    }

    function _commitBars(bars, save) {
        globalState.extraBars = bars;
        globalState.sanitizeExtraBars();
        globalState.sanitizeBarLayouts();
        if (save) savePrefs();
    }

    function firstFreeBarEdge() {
        var prim = globalState.topBarPosition;
        var order = [barOppositeEdge[prim]].concat(globalState.barEdgeKeys);
        for (var i = 0; i < order.length; i++) if (globalState.barEdgeFree(order[i])) return order[i];
        return "";
    }

    function addExtraBar(edge) {
        if (!edge) edge = firstFreeBarEdge();
        if (!edge || !globalState.barEdgeFree(edge)) return;
        globalState.closeAll(true);
        var bars = _cloneBars();
        bars.push({ edge: edge, size: globalState.barSize, autoHide: false, start: [], center: [], end: [] });
        _commitBars(bars, true);
        globalState.barEditEdge = edge;
    }

    function barCount() { return globalState.extraBars.length + 1; }

    function removeBar(edge) {
        console.log("[bars] remove", edge, "of", barCount());
        if (barCount() <= 1 || barSizeAt(edge) <= 0) return;
        if (barIdOf(edge) === "") {
            globalState.shellMode = "notch";
            swapHostTo(globalState.extraBars[0].edge);
        }
        globalState.closeAll(true);
        _commitBars(_cloneBars().filter(function (b) { return b.edge !== edge; }), true);
        if (globalState.barEditEdge === edge) globalState.barEditEdge = "";
    }

    function _hostLists() {
        if (globalState.shellMode === "island") return { start: globalState.barLayoutIsland.slice(), center: [], end: [] };
        var n = globalState.barLayoutNotch;
        return { start: n.left.slice(), center: n.center.slice(), end: n.right.slice() };
    }

    function swapHostTo(edge) {
        var x = globalState.extraBarAt(edge);
        if (!x) return;
        globalState.closeAll(true);
        var old = _hostLists();
        var prev = { edge: globalState.topBarPosition, size: globalState.barSize, autoHide: globalState.islandAutoHide,
                     style: globalState.shellMode === "pills" ? "pills" : "full", start: old.start, center: old.center, end: old.end };
        var bars = _cloneBars().map(function (b) { return b.edge === edge ? prev : b; });
        globalState.barLayoutNotch = { left: x.start.slice(), center: x.center.slice(), right: x.end.slice() };
        globalState.barLayoutIsland = x.start.concat(x.center, x.end);
        globalState.barSize = x.size;
        globalState.islandAutoHide = !!x.autoHide;
        globalState.islandAutoHideRevealed = !x.autoHide;
        globalState.topBarPosition = edge;
        if (x.style === "pills") globalState.shellMode = "pills";
        else if (globalState.shellMode === "pills") globalState.shellMode = "notch";
        _commitBars(bars, true);
    }

    function barAutoHideOf(edge) {
        if (barIdOf(edge) === "") return globalState.islandAutoHide;
        var b = globalState.extraBarAt(edge);
        return !!(b && b.autoHide);
    }
    function setBarAutoHide(edge, on) {
        if (barIdOf(edge) === "") { globalState.setIslandAutoHide(on); return; }
        var bars = _cloneBars();
        bars.forEach(function (b) { if (b.edge === edge) b.autoHide = on; });
        _commitBars(bars, true);
    }

    function barStyleOf(edge) {
        if (barIdOf(edge) === "") return globalState.shellMode === "island" ? "island" : globalState.shellMode === "pills" ? "pills" : "full";
        return globalState.barIsPills(edge) ? "pills" : "full";
    }
    function setBarStyle(edge, style) {
        if (barIdOf(edge) !== "" && style !== "island") {
            globalState.closeAll(true);
            var bars = _cloneBars();
            bars.forEach(function (b) { if (b.edge === edge) b.style = style === "pills" ? "pills" : "full"; });
            _commitBars(bars, true);
            return;
        }
        if (barIdOf(edge) !== "") swapHostTo(edge);
        setShellMode(style === "island" ? "island" : style === "pills" ? "pills" : "notch");
    }
    function setBarGap(v) {
        globalState.barModuleGap = Math.max(0, Math.min(globalState.barGapMax, Math.round(v)));
        savePrefs();
    }

    function moveBar(from, to) {
        if (from === to || !globalState.barEdgeFree(to)) return;
        if (globalState.barEditEdge === from) globalState.barEditEdge = to;
        if (from === globalState.topBarPosition) { setTopBarPosition(to); return; }
        globalState.closeAll(true);
        var bars = _cloneBars();
        bars.forEach(function (b) { if (b.edge === from) b.edge = to; });
        _commitBars(bars, true);
    }

    function barSizeAt(edge) {
        if (edge === globalState.topBarPosition) return globalState.barSize;
        var b = globalState.extraBarAt(edge);
        return b ? b.size : 0;
    }

    function setBarSize(edge, v, save) {
        v = globalState.clampBarSize(v);
        if (edge === globalState.topBarPosition) globalState.barSize = v;
        else {
            var bars = _cloneBars();
            bars.forEach(function (b) { if (b.edge === edge) b.size = v; });
            globalState.extraBars = bars;
        }
        if (save) savePrefs();
    }

    function commitBarModules(state) {
        globalState.barLayoutIsland = state.island;
        globalState.barLayoutNotch = state.notch;
        var bars = _cloneBars();
        bars.forEach(function (b) {
            var e = state.extras[b.edge];
            if (e) { b.start = e.start; b.center = e.center; b.end = e.end; }
        });
        _commitBars(bars, true);
    }

    function barState() {
        var ex = {};
        globalState.extraBars.forEach(function (b) { ex[b.edge] = { start: b.start, center: b.center, end: b.end }; });
        return { island: globalState.barLayoutIsland, notch: globalState.barLayoutNotch, extras: ex };
    }
    function barTitle(edge) { return tr("bar_at_" + edge); }
    function barIdOf(edge) { return edge === globalState.topBarPosition ? "" : edge; }
    function barZonesOf(edge) {
        if (barIdOf(edge) !== "") return ["start", "center", "end"];
        return globalState.shellMode === "island" ? ["island"] : ["left", "center", "right"];
    }
    function barZoneModules(edge, zone) {
        return BarLogic.listFor(barState(), barIdOf(edge), zone).filter(function (k) { return globalState.barModules[k]; });
    }

    function placeBarModule(key, edge, zone, before) {
        var st = BarLogic.tentative(barState(), key, barIdOf(edge), { bar: barIdOf(edge), zone: zone, before: before || "" }, globalState.shellMode === "island");
        if (!globalState.barModules[key]) setBarModuleVisible(key, true);
        commitBarModules(st);
    }

    function nudgeBarModule(key, edge, zone, dir) {
        var zones = barZonesOf(edge), list = barZoneModules(edge, zone), i = list.indexOf(key);
        if (i === -1) return;
        if (dir < 0 && i > 0) { placeBarModule(key, edge, zone, list[i - 1]); return; }
        if (dir > 0 && i < list.length - 1) { placeBarModule(key, edge, zone, list[i + 2] || ""); return; }
        var z = zones.indexOf(zone) + dir;
        if (z < 0 || z >= zones.length) return;
        var next = barZoneModules(edge, zones[z]);
        placeBarModule(key, edge, zones[z], dir > 0 ? (next[0] || "") : "");
    }

    function removeBarModule(key, edge) {
        var st = BarLogic.cloneState(barState());
        function drop(l) { return l.filter(function (k) { return k !== key; }); }
        if (barIdOf(edge) === "") {
            st.island = drop(st.island);
            st.notch = { left: drop(st.notch.left), center: drop(st.notch.center), right: drop(st.notch.right) };
        } else {
            var e = st.extras[edge];
            ["start", "center", "end"].forEach(function (z) { e[z] = drop(e[z]); });
        }
        commitBarModules(st);
    }

    function moveBarModuleBetween(key, fromEdge, toEdge, zone, before) {
        var st = BarLogic.tentative(barState(), key, barIdOf(fromEdge), { bar: barIdOf(toEdge), zone: zone, before: before || "" }, globalState.shellMode === "island");
        commitBarModules(st);
    }

    function cloneBar(edge) {
        var to = firstFreeBarEdge();
        if (!to || barSizeAt(edge) <= 0) return;
        var src = barIdOf(edge) === "" ? _hostLists() : globalState.extraBarAt(edge);
        globalState.closeAll(true);
        var bars = _cloneBars();
        bars.push({ edge: to, size: barSizeAt(edge), autoHide: barAutoHideOf(edge), start: src.start.slice(), center: src.center.slice(), end: src.end.slice() });
        _commitBars(bars, true);
        globalState.barEditEdge = to;
    }
    function toggleBarModuleOn(key, edge) {
        var st = barState(), bar = barIdOf(edge);
        if (BarLogic.barHas(st, bar, key) && globalState.barModules[key]) removeBarModule(key, edge);
        else placeBarModule(key, edge, barZonesOf(edge)[barZonesOf(edge).length - 1], "");
    }
    function barModuleOn(key, edge) { return globalState.barModules[key] && BarLogic.barHas(barState(), barIdOf(edge), key); }

    function barModuleAnchor(key) {
        var host = unifiedFrame.topBarContent.barLayout.itemsFor(key)[0] || null;
        if (BarLogic.barHas(barState(), "", key) && host && host.parent && host.parent.visible) return host;
        var layer = unifiedFrame.frameRoot.extraBarsLayer;
        for (var i = 0; i < globalState.extraBars.length; i++) {
            var items = layer.barFor(globalState.extraBars[i].edge).moduleItems();
            for (var j = 0; j < items.length; j++) if (items[j].key === key) return items[j].item;
        }
        return host;
    }
}
