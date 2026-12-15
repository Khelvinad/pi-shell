import QtQuick
import QtQuick.Window
import "../i18n/apps.js" as AppStrings
import "../ui" as RevealUi

// Shared app base: open state, palette, i18n (tx: Spanish + English key), toast, tooltip
Window {
    property var gs
    property var colors
    property string openFlag: ""
    property string extraKind: ""
    property int  inst: 0
    property bool extraOpen: true
    readonly property bool winOpen: inst === 0 ? (gs && openFlag ? !!gs[openFlag] : false) : extraOpen

    function closeWin() {
        if (inst === 0) { if (gs) gs[openFlag] = false; return; }
        extraOpen = false;
        var g = gs, n = inst, k = extraKind;
        if (g && typeof g.closeAppExtra === "function") Qt.callLater(function () { g.closeAppExtra(k, n); });
    }

    color: "transparent"

    // App content lives in appBody: the window's root item has no parent for the palette reveal's layer
    default property alias appContent: appBody.data
    Item { id: appBody; anchors.fill: parent }

    readonly property bool   glass: gs ? (gs.alloyGlassEnabled !== undefined ? gs.alloyGlassEnabled : gs.glassMode) : false
    readonly property real alloyOpacity: gs && gs.alloyGlassOpacity !== undefined ? gs.alloyGlassOpacity : 0.87
    readonly property real alloyLine: gs && gs.alloyOutlineStrength !== undefined ? gs.alloyOutlineStrength : 0.65
    function alloySurface(c) { return glass ? ga(c, alloyOpacity) : c; }
    readonly property bool   light: gs ? gs.colorMode === "light" : false
    readonly property bool   themeSwitching: colors ? colors.switching === true : false
    readonly property real   fs:    gs ? gs.fontScale : 1
    readonly property string fontA: gs ? gs.fontPrimary : "sans-serif"
    readonly property string fontB: gs ? gs.fontSecondary : "sans-serif"
    readonly property bool   h24:   gs ? gs.clockFormat24h : true
    readonly property string lang:  gs ? gs.language : "es"

    readonly property color cPrimary:   colors ? colors.primary         : "#D0BCFF"
    readonly property color cOnPrimary: colors ? colors.colorOnPrimary  : "#381E72"
    readonly property color cPrimCont:  colors ? colors.primaryCont     : "#4F378B"
    readonly property color cSurface:   colors ? (colors.alloySurface !== undefined ? colors.alloySurface : colors.surface) : "#1C1B1F"
    readonly property color cSurfElev:  colors ? (colors.alloyRaised !== undefined ? colors.alloyRaised : colors.surfaceElevated) : "#2A2535"
    readonly property color cSurfHigh:  colors ? (colors.alloyHigh !== undefined ? colors.alloyHigh : colors.surfaceHigh) : "#332E45"
    readonly property color cSurfPop:   colors ? (colors.alloyPop !== undefined ? colors.alloyPop : colors.surfacePop) : "#3D3655"
    readonly property color cSurfVar:   colors ? (colors.alloyVariant !== undefined ? colors.alloyVariant : colors.surfaceVar) : "#49454F"
    readonly property color cSurfDeep:  colors ? (colors.alloyDeep !== undefined ? colors.alloyDeep : colors.surfaceDeep) : "#1E1B26"
    readonly property color cOnSurface: colors ? (colors.alloyText !== undefined ? colors.alloyText : colors.colorOnSurface) : "#E6E1E5"
    readonly property color cOnSurfVar: colors ? (colors.alloySecondaryText !== undefined ? colors.alloySecondaryText : colors.colorOnSurfVar) : "#CAC4D0"
    readonly property color cMuted:     colors ? (colors.alloyOutline !== undefined ? colors.alloyOutline : colors.muted) : "#8E8A93"
    readonly property color cMutedDeep: colors ? (colors.alloyOutlineVariant !== undefined ? colors.alloyOutlineVariant : colors.mutedDeep) : "#49454F"
    readonly property color cSecCont:   colors ? colors.secondaryCont   : "#4A4458"
    readonly property color cTertiary:  colors ? colors.tertiary        : "#EFB8C8"
    readonly property color cAccent:    colors ? colors.accent          : "#CCC2DC"
    readonly property color cError:     colors ? colors.error           : "#F2B8B5"
    readonly property color cPositive:  colors ? colors.positive        : "#A8D8A8"

    function rc(r) { return r * (gs ? Math.max(0, Math.min(1.4, gs.m3CornerApps)) : 1); }
    function ga(c, a) { if (typeof c === "string") c = Qt.tint(c, "transparent"); return Qt.rgba(c.r, c.g, c.b, a); }
    function cdark(c) { return light ? c : Qt.darker(c, 1.85); }
    function px(n) { return Math.round(n * fs); }
    function tx(es, en) {
        if (lang === "es") return es;
        var base = en !== undefined ? en : es;
        if (lang === "en") return base;
        var entry = AppStrings.strings[base];
        return (entry && entry[lang]) || base;
    }

    function fileUrl(p) { return p ? "file://" + p.split("/").map(encodeURIComponent).join("/") : ""; }
    function fmtSize(b) {
        if (b === undefined || b === null || b < 0) return "—";
        if (b < 1024) return b + " B";
        var u = ["KB", "MB", "GB", "TB", "PB"], i = -1;
        do { b /= 1024; i++; } while (b >= 1024 && i < u.length - 1);
        return (b >= 100 ? b.toFixed(0) : b.toFixed(1)) + " " + u[i];
    }
    function fmtDur(sec) {
        if (!sec || sec < 0) return "0:00";
        sec = Math.round(sec);
        var h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60), s = sec % 60;
        return (h > 0 ? h + ":" + (m < 10 ? "0" : "") : "") + m + ":" + (s < 10 ? "0" : "") + s;
    }

    property int    toastMs: 3600
    property string toastText: ""
    property bool   toastErr: false
    function toast(t, err) { toastText = String(t); toastErr = !!err; toastTimer.restart(); }
    Timer { id: toastTimer; interval: toastMs; onTriggered: toastText = "" }

    property string tipText: ""
    property var    tipItem: null
    property bool   tipShown: false
    property real   tipX: 0
    property real   tipY: 0
    function showTip(t, item) { tipItem = item; tipText = t; tipShown = false; tipTimer.restart(); }
    function hideTip(item) {
        if (item && item !== tipItem) return;
        tipTimer.stop(); tipShown = false; tipItem = null;
    }
    Timer {
        id: tipTimer
        interval: 550
        onTriggered: {
            if (!tipItem) return;
            var g = tipItem.mapToItem(null, tipItem.width / 2, tipItem.height + 6);
            tipX = g.x; tipY = g.y; tipShown = true;
        }
    }

    RevealUi.RevealLayer { placeByCompositor: true; target: appBody }
}
