import QtQuick
import "../appkit"
import "../theme"

AppWindow {
    readonly property alias shp: shp

    readonly property color bgWindow:  glass ? ga(m3Cont, 0.6) : m3Cont
    function lumOf(c) { if (typeof c === "string") c = Qt.tint(c, "transparent"); return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b; }
    readonly property color cDarkest: {
        var cs = [cSurface, cSurfElev, cSurfHigh, cSurfPop, cSurfVar, cPrimCont, cSecCont, cMutedDeep];
        if (!light) cs = cs.concat([cOnPrimary, cPrimary, cTertiary, cAccent, cMuted]);
        var best = cs[0], bl = lumOf(cs[0]);
        for (var i = 1; i < cs.length; i++) { var l = lumOf(cs[i]); if (l < bl) { bl = l; best = cs[i]; } }
        return best;
    }
    readonly property color bgLyrFull: glass ? ga(cDarkest, 0.82) : cDarkest
    readonly property color bgSide:    "transparent"
    readonly property color bgCont:    glass ? ga(m3Low, 0.7) : m3Low
    readonly property color bgField:   m3Highest
    readonly property color bgPop:     m3High
    readonly property color lineCol:   ga(m3OutlineVar, 0.7)
    readonly property color hovCol:    ga(cOnSurface, 0.08)
    readonly property color selCol:    m3SecCont
    readonly property color trackCol:  m3High

    function mixc(a, b, t) { if (typeof a === "string") a = Qt.tint(a, "transparent"); if (typeof b === "string") b = Qt.tint(b, "transparent"); return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t); }
    function css(c) { return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + c.a.toFixed(3) + ")"; }
    readonly property color m3Lowest:   light ? mixc(cSurface, "#ffffff", 0.7) : Qt.darker(cSurface, 1.3)
    readonly property color m3Low:      mixc(mixc(cSurface, cOnSurface, light ? 0.025 : 0.035), cPrimary, 0.015)
    readonly property color m3Cont:     mixc(mixc(cSurface, cOnSurface, light ? 0.045 : 0.06), cPrimary, 0.02)
    readonly property color m3High:     mixc(mixc(cSurface, cOnSurface, light ? 0.065 : 0.095), cPrimary, 0.02)
    readonly property color m3Highest:  mixc(mixc(cSurface, cOnSurface, light ? 0.09 : 0.135), cPrimary, 0.02)
    readonly property color m3OnPrimCont: light ? mixc(cPrimary, "#000000", 0.6) : mixc(cPrimary, "#ffffff", 0.55)
    readonly property color m3SecCont:  cSecCont
    readonly property color m3OnSecCont: light ? mixc(cOnSurface, cPrimary, 0.25) : mixc(cOnSurface, cPrimary, 0.15)
    readonly property color m3TerCont:  mixc(cSurface, cTertiary, light ? 0.3 : 0.32)
    readonly property color m3OnTerCont: light ? mixc(cTertiary, "#000000", 0.6) : mixc(cTertiary, "#ffffff", 0.55)
    readonly property color m3OnError:  Qt.darker(cError, 3)
    readonly property color m3ErrCont:  mixc(cSurface, cError, light ? 0.25 : 0.3)
    readonly property color m3OnErrCont: light ? mixc(cError, "#000000", 0.55) : mixc(cError, "#ffffff", 0.55)
    readonly property color m3InvSurf:  cOnSurface
    readonly property color m3InvOnSurf: cSurface
    readonly property color m3Outline:  cMuted
    readonly property color m3OutlineVar: mixc(cSurface, cOnSurface, light ? 0.2 : 0.22)
    readonly property color bgPane:     glass ? ga(cSurface, 0.55) : cSurface

    readonly property var typeScale: ({
        displayLarge: [57, 64, 400], displayMedium: [45, 52, 400], displaySmall: [36, 44, 400],
        headlineLarge: [32, 40, 400], headlineMedium: [28, 36, 400], headlineSmall: [24, 32, 400],
        titleLarge: [22, 28, 400], titleMedium: [16, 24, 500], titleSmall: [14, 20, 500],
        bodyLarge: [16, 24, 400], bodyMedium: [14, 20, 400], bodySmall: [12, 16, 400],
        labelLarge: [14, 20, 500], labelMedium: [12, 16, 500], labelSmall: [11, 16, 500]
    })
    function tw(role, emph) { var b = typeScale[role][2]; return emph ? (b >= 500 ? 700 : 600) : b; }

    readonly property var springTok: ({
        spatialFast: [800, 0.6], spatialDefault: [380, 0.8], spatialSlow: [200, 0.8],
        effectsFast: [3800, 1.0], effectsDefault: [1600, 1.0], effectsSlow: [800, 1.0]
    })
    function sk(tok) { return springTok[tok][0]; }
    function sz(tok) { return springTok[tok][1]; }

    M3Shapes { id: shp; count: 180 }

}
