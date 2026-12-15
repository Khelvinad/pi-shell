import QtQuick

// Bar module layouts, extra bars per edge and the notch control-center / overview editor
AppsState {
    readonly property var barModuleKeys: ["control", "search", "audio", "clock", "settings", "workspaces", "windows", "gaming", "clipboard", "privacy", "notifications", "wifi", "bluetooth", "battery", "session", "weather", "monitor"]
    property var barLayoutIsland: ["audio", "monitor", "weather", "clipboard", "clock", "notifications", "settings", "workspaces", "bluetooth", "wifi", "session"]

    property var barLayoutNotch: ({
        left:   ["audio", "monitor", "weather", "clipboard", "settings", "workspaces"],
        center: ["clock"],
        right:  ["notifications", "workspaces", "bluetooth", "wifi", "session"]
    })

    function _knownUnique(list, keys, seen) {
        return (Array.isArray(list) ? list : []).filter(function (k) {
            if (keys.indexOf(k) === -1 || seen[k]) return false;
            seen[k] = true;
            return true;
        });
    }

    readonly property var  barEdgeKeys: ["top", "bottom", "left", "right"]
    readonly property real barBaseSize: 54
    readonly property real barSizeMin: 6
    readonly property real barSizeMax: 300
    property real barSize: 71
    property var  extraBars: [{ edge: "bottom", size: 96, autoHide: false, style: "pills", start: [], center: ["search", "windows"], end: [] }]
    readonly property real islandMorphMaxSize: 46           // island bars this thin open modules inside the island
    property real barModuleGap: 4                 // space between modules; on pills bars, between pills
    readonly property real barGapMax: 40
    property int  barLayoutVersion: 1
    property bool barResizing: false
    property string barEditEdge: ""
    property string barMoveFrom: ""
    // a bar drag is in progress: the editor window drops its input region so the drag isn't cancelled
    property bool barEditHeld: false
    property string barMoveTarget: ""
    property bool barPickPosition: false
    property string editExplorer: ""
    property bool editDesktopConfigOpen: false
    property bool taskbarConfigOpen: false
    property bool wifiConfigOpen: false
    readonly property var configurableModules: ["windows", "wifi"]
    // Wi-Fi bar module options (edit mode ⚙): activity arrows beside the icon, live Mbps to its left
    property bool wifiShowArrows: false
    property bool wifiShowSpeed: false
    // Taskbar hover effect: "zoom" grows the hovered icon, "wave" lifts it and its neighbours
    property string taskbarHoverFx: "zoom"
    property real taskbarWaveLift: 12
    property int taskbarWaveReach: 2
    readonly property bool netRateWanted: (wifiShowArrows || wifiShowSpeed) && moduleOnBars("wifi")
    property bool audioModuleVert: false

    function extraBarAt(edge) {
        for (var i = 0; i < extraBars.length; i++) if (extraBars[i].edge === edge) return extraBars[i];
        return null;
    }
    function hostBarHas(key) {
        var host = shellMode === "island" ? barLayoutIsland : barLayoutNotch.left.concat(barLayoutNotch.center, barLayoutNotch.right);
        return !!barModules[key] && host.indexOf(key) !== -1;
    }
    function moduleOnBars(key) {
        if (!barModules[key]) return false;
        var host = shellMode === "island" ? barLayoutIsland : barLayoutNotch.left.concat(barLayoutNotch.center, barLayoutNotch.right);
        if (host.indexOf(key) !== -1) return true;
        return extraBars.some(function (b) { return b.start.concat(b.center, b.end).indexOf(key) !== -1; });
    }
    // pills style: host bar via shellMode, extra bars via their own style
    function barIsPills(edge) {
        if (edge === topBarPosition) return shellMode === "pills";
        var b = extraBarAt(edge);
        return !!(b && b.style === "pills");
    }
    function pillThickU(size) {                  // pill thickness in the bar's unscaled (36 px row) units
        var k = barContentScale(Math.max(barSizeMin, size));
        return Math.max(20, Math.min(44, size / k - 12));
    }
    function pillPadU(size) { return Math.max(6, (pillThickU(size) - 28) / 2); }
    function pillSpacing(size, pills) { return pills ? barModuleGap + 2 * pillPadU(size) : barModuleGap; }
    function barEdgeFree(edge) { return edge !== topBarPosition && !extraBarAt(edge); }
    function barContentScale(s) {
        if (s >= 40) return Math.max(1, s / barBaseSize);
        return Math.min(s / 36, 0.62 + 0.38 * (s - 24) / (barBaseSize - 24));
    }
    function clampBarSize(v) { return Math.round(Math.max(barSizeMin, Math.min(barSizeMax, Number(v) || barBaseSize))); }

    function sanitizeExtraBars() {
        var edges = {}, out = [];
        (Array.isArray(extraBars) ? extraBars : []).forEach(function (b) {
            if (!b || barEdgeKeys.indexOf(b.edge) === -1 || b.edge === topBarPosition || edges[b.edge] || out.length >= 3) return;
            edges[b.edge] = true;
            var seen = {};
            out.push({ edge: b.edge, size: clampBarSize(b.size), autoHide: !!b.autoHide, style: b.style === "pills" ? "pills" : "full", start: _knownUnique(b.start, barModuleKeys, seen),
                       center: _knownUnique(b.center, barModuleKeys, seen), end: _knownUnique(b.end, barModuleKeys, seen) });
        });
        extraBars = out;
    }

    function sanitizeBarLayouts() {
        barLayoutIsland = _knownUnique(barLayoutIsland, barModuleKeys, {});
        var src = (barLayoutNotch && typeof barLayoutNotch === "object") ? barLayoutNotch : {};
        var seen = {};
        barLayoutNotch = { left: _knownUnique(src.left, barModuleKeys, seen), center: _knownUnique(src.center, barModuleKeys, seen), right: _knownUnique(src.right, barModuleKeys, seen) };
    }

    function migrateHiddenModules() {
        var hidden = barModuleKeys.filter(function (k) { return barModules[k] === false; });
        if (hidden.length === 0) return;
        function keep(l) { return l.filter(function (k) { return hidden.indexOf(k) === -1; }); }
        barLayoutIsland = keep(barLayoutIsland);
        barLayoutNotch = { left: keep(barLayoutNotch.left), center: keep(barLayoutNotch.center), right: keep(barLayoutNotch.right) };
        extraBars = extraBars.map(function (b) { return Object.assign({}, b, { start: keep(b.start), center: keep(b.center), end: keep(b.end) }); });
        var bm = Object.assign({}, barModules);
        hidden.forEach(function (k) { bm[k] = true; });
        barModules = bm;
    }

    readonly property var  ncCcKeys: ["bright", "vol", "mic", "wifi", "bt", "dark", "dnd", "term", "shot", "rec", "perf", "saver", "plane", "eye"]
    readonly property var  ncCcSliderKeys: ["bright", "vol", "mic"]
    readonly property var  ncDashKeys: ["weather", "cal", "mon", "aud", "clip", "fetch"]
    readonly property int  ncCcMaxRows: 5
    property bool   ncEditMode:   false
    property string ncCcSelected: ""
    property var    ncCcRows:     ncCcDefaultRows()
    property var    ncDashOrder:  ncDashKeys.slice()

    readonly property var ncCcHidden: ncCcKeys.filter(function (k) {
        for (var r = 0; r < ncCcRows.length; r++)
            for (var i = 0; i < ncCcRows[r].length; i++) if (ncCcRows[r][i].k === k) return false;
        return true;
    })

    readonly property var ncDashHidden: ncDashKeys.filter(function (k) { return ncDashOrder.indexOf(k) === -1; })

    function ncCcDefaultRows() {
        return [
            [{ k: "bright", w: 1 }],
            [{ k: "vol", w: 1.3 }, { k: "mic", w: 0.7 }],
            [{ k: "wifi", w: 1.4 }, { k: "bt", w: 0.6 }],
            [{ k: "dark", w: 1 }, { k: "dnd", w: 1 }, { k: "term", w: 1 }, { k: "shot", w: 1 }, { k: "rec", w: 1 }],
            [{ k: "perf", w: 1 }, { k: "saver", w: 1 }, { k: "plane", w: 1 }, { k: "eye", w: 1 }]
        ];
    }

    function ncCcIsSlider(k) { return ncCcSliderKeys.indexOf(k) !== -1; }
    function ncCcRowSum(row) { var s = 0; for (var i = 0; i < row.length; i++) s += row[i].w; return s; }
    function ncCcClone()     { return ncCcRows.map(function (r) { return r.map(function (it) { return { k: it.k, w: it.w }; }); }); }

    function ncCcFind(rows, k) {
        for (var r = 0; r < rows.length; r++)
            for (var i = 0; i < rows[r].length; i++) if (rows[r][i].k === k) return { r: r, i: i };
        return null;
    }

    function ncCcNormRows(rows) {
        return rows.filter(function (r) { return r.length > 0; }).map(function (r) {
            var avg = ncCcRowSum(r) / r.length || 1;
            return r.map(function (it) { return { k: it.k, w: Math.round(it.w / avg * 1000) / 1000 }; });
        });
    }

    function ncCcCommit(rows) {
        ncCcRows = ncCcNormRows(rows);
        savePrefs();
    }

    function _sanitizedCcRows() {
        var seen = {}, out = [];
        (Array.isArray(ncCcRows) ? ncCcRows : []).forEach(function (row) {
            if (!Array.isArray(row)) return;
            var cur = [];
            row.forEach(function (it) {
                if (!it || ncCcKeys.indexOf(it.k) === -1 || seen[it.k]) return;
                seen[it.k] = true;
                var w = Number(it.w);
                if (!(w > 0)) w = 1;
                cur.push({ k: it.k, w: Math.max(0.05, Math.min(50, w)) });
            });
            if (cur.length) out.push(cur);
        });
        while (out.length > ncCcMaxRows) { var extra = out.pop(); out[out.length - 1] = out[out.length - 1].concat(extra); }
        return out;
    }

    function sanitizeNcLayout() {
        ncCcRows = ncCcNormRows(_sanitizedCcRows());
        ncDashOrder = _knownUnique(ncDashOrder, ncDashKeys, {});
    }

    function ncCcDrop(k, row, index, newRow) {
        var rows = ncCcClone(), p = ncCcFind(rows, k);
        if (!p) return;
        var item = rows[p.r].splice(p.i, 1)[0];
        if (newRow) {
            var after = rows.filter(function (x) { return x.length > 0; }).length + 1;
            if (after > ncCcMaxRows) return;
            item.w = 1;
            rows.splice(Math.max(0, Math.min(rows.length, row)), 0, [item]);
        } else {
            if (row < 0 || row >= rows.length) return;
            var t = rows[row];
            if (row !== p.r) item.w = t.length ? ncCcRowSum(t) / t.length : 1;
            t.splice(Math.max(0, Math.min(t.length, index)), 0, item);
        }
        ncCcCommit(rows);
    }

    function ncCcSetWeights(r, i, a, b) {
        var rows = ncCcClone();
        if (!rows[r] || !rows[r][i] || !rows[r][i + 1]) return;
        rows[r][i].w = Math.max(0.05, a);
        rows[r][i + 1].w = Math.max(0.05, b);
        ncCcCommit(rows);
    }

    function ncCcRemove(k) {
        var rows = ncCcClone(), p = ncCcFind(rows, k);
        if (!p) return;
        rows[p.r].splice(p.i, 1);
        if (ncCcSelected === k) ncCcSelected = "";
        ncCcCommit(rows);
    }

    function ncCcAdd(k) {
        if (ncCcKeys.indexOf(k) === -1 || ncCcFind(ncCcRows, k)) return;
        var rows = ncCcClone();
        var last = rows.length ? rows[rows.length - 1] : null;
        var lastIsButtons = !!last && last.every(function (it) { return !ncCcIsSlider(it.k); });
        if (!ncCcIsSlider(k) && lastIsButtons && last.length < 5) last.push({ k: k, w: ncCcRowSum(last) / last.length });
        else if (rows.length < ncCcMaxRows) rows.push([{ k: k, w: 1 }]);
        else {
            var t = rows[0];
            rows.forEach(function (r) { if (r.length < t.length) t = r; });
            t.push({ k: k, w: ncCcRowSum(t) / t.length });
        }
        ncCcCommit(rows);
    }

    function ncDashMove(k, dir) {
        var o = ncDashOrder.slice(), i = o.indexOf(k), j = i + dir;
        if (i === -1 || j < 0 || j >= o.length) return;
        o[i] = o[j]; o[j] = k;
        ncDashOrder = o; savePrefs();
    }

    function ncDashRemove(k) { ncDashOrder = ncDashOrder.filter(function (x) { return x !== k; }); savePrefs(); }

    function ncDashAdd(k) {
        if (ncDashKeys.indexOf(k) === -1 || ncDashOrder.indexOf(k) !== -1) return;
        ncDashOrder = ncDashOrder.concat([k]); savePrefs();
    }

    function closeControlPanels() { notchControlOpen = false; islandControlOpen = false; }

    function ncResetLayout(page) {
        if (page === 0) { ncCcRows = ncCcDefaultRows(); ncCcSelected = ""; }
        else ncDashOrder = ncDashKeys.slice();
        savePrefs();
    }
}
