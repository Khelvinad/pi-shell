import QtQuick

// ShellPalette roles from an exported resolved palette; defaults = M3 baseline dark
QtObject {
    property color primary: "#D0BCFF"
    property color colorOnPrimary: "#381E72"
    property color primaryCont: "#4F378B"
    property color surface: "#1C1B1F"
    property color surfaceElevated: "#2A2535"
    property color surfaceHigh: "#332E45"
    property color surfacePop: "#3D3655"
    property color surfaceDeep: "#1E1B26"
    property color surfaceLowest: "#0F0D13"
    property color surfaceVar: "#49454F"
    property color colorOnSurface: "#E6E1E5"
    property color colorOnSurfVar: "#CAC4D0"
    property color muted: "#8E8A93"
    property color mutedDeep: "#49454F"
    property color secondaryCont: "#4A4458"
    property color tertiary: "#EFB8C8"
    property color accent: "#CCC2DC"
    property color accentAlt: "#633B48"
    property color error: "#F2B8B5"
    property color colorOnPrimaryCont: "#EADDFF"
    property color colorOnSecondary: "#332D41"
    property color colorOnSecondaryCont: "#E8DEF8"
    property color colorOnTertiary: "#492532"
    property color tertiaryCont: "#633B48"
    property color colorOnTertiaryCont: "#FFD8E4"
    property color colorOnError: "#601410"
    property color errorCont: "#8C1D18"
    property color colorOnErrorCont: "#F9DEDC"
    property color inverseSurface: "#E6E1E5"
    property color inverseOnSurface: "#313033"
    property color inversePrimary: "#6750A4"
    property color toggleOn: "#7C4DCC"
    property color positive: "#A8D8A8"
    property color darkPrimary: "#D0BCFF"
    property color darkOnSurface: "#E6E1E5"

    // defaults captured at startup, restored for users that never exported a theme
    property var _defaults: null
    Component.onCompleted: { var d = {}; for (var k in this) if (typeof this[k] !== "function" && k[0] !== "_" && k !== "objectName") { var v = this[k]; d[k] = (typeof v === "object" && v !== null) ? String(v) : v; } _defaults = d; }  // String(): color reads are live references in Qt 6
    function reset() { if (_defaults) for (var k in _defaults) { try { this[k] = _defaults[k]; } catch (e) {} } }
    function apply(p) {
        if (!p || typeof p !== "object") return;
        for (var k in p) {
            var dst = k === "deskPrimary" ? "darkPrimary" : k === "deskOnSurface" ? "darkOnSurface" : k;
            if (dst in this && typeof p[k] === "string" && /^#[0-9a-fA-F]{6,8}$/.test(p[k])) this[dst] = p[k];
        }
    }
}
