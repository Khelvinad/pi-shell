import QtQuick

// Shell color roles (preset, matugen or M3 baseline); one coalesced tween moves every role in lockstep
QtObject {
    id: sp
    property QtObject gs
    property QtObject roles
    function pick(preset, mat, light, dark) { return _preset ? preset : (gs.walLoaded ? mat : (_light ? light : dark)) }
    readonly property bool _light: gs.colorMode === "light"
    readonly property bool _preset: gs.paletteSource === "preset" && gs.presetApplyQuickshell
    // Brain Shell's neutral base with Iridium's Matugen-driven accent colors.
    readonly property bool _brainNeutrals: gs.paletteSource === "matugen"
    // Alloy surfaces use complete wallpaper roles without changing the legacy
    // palette consumed by protected bar/launcher/overview components.
    readonly property color alloySurface: pick(roles.surface, gs.matSurface, "#FFFBFE", "#1C1B1F")
    readonly property color alloyRaised: pick(roles.surfaceElevated, gs.matSurfaceContainer, "#F3EDF7", "#2A2535")
    readonly property color alloyHigh: pick(roles.surfaceHigh, gs.matSurfaceContainerHigh, "#ECE6F0", "#332E45")
    readonly property color alloyPop: pick(roles.surfacePop, gs.matSurfaceContainerHighest, "#E6E0E9", "#3D3655")
    readonly property color alloyDeep: pick(roles.surfaceDeep, gs.matSurfaceContainerLow, "#F7F2FA", "#1E1B26")
    readonly property color alloyVariant: pick(roles.surfaceVar, gs.matSurfaceVariant, "#E7E0EC", "#49454F")
    readonly property color alloyOutlineVariant: pick(roles.mutedDeep, gs.matOutlineVariant, "#CAC4D0", "#49454F")
    readonly property color alloyOutline: pick(roles.muted, gs.matOutline, "#79747E", "#8E8A93")
    readonly property color alloyText: pick(roles.colorOnSurface, gs.matOnSurface, "#1D1B20", "#E6E1E5")
    readonly property color alloySecondaryText: pick(roles.colorOnSurfVar, gs.matOnSurfaceVariant, "#49454F", "#CAC4D0")
    readonly property bool switching: _anim.running || _instantHold
    // Jump to the new palette in one frame (palette reveal); `switching` makes M3ColorAnim jump too
    property bool instant: false
    property bool _instantHold: false
    property Timer _instantTimer: Timer { interval: 160; onTriggered: { sp._instantHold = false; sp.instant = false; } }

    readonly property var _target: {
        var o = {
            primary: pick(roles.primary, gs.matPrimary, "#6750A4", "#D0BCFF"),
            colorOnPrimary: pick(roles.colorOnPrimary, gs.matOnPrimary, "#FFFFFF", "#381E72"),
            primaryCont: pick(roles.primaryCont, gs.matPrimaryContainer, "#EADDFF", "#4F378B"),
            surface: _brainNeutrals ? "#0B0B0B" : pick(roles.surface, gs.matSurface, "#FFFBFE", "#1C1B1F"),
            surfaceElevated: _brainNeutrals ? "#111111" : pick(roles.surfaceElevated, gs.matSurfaceContainer, "#F3EDF7", "#2A2535"),
            surfaceHigh: _brainNeutrals ? "#191919" : pick(roles.surfaceHigh, gs.matSurfaceContainerHigh, "#ECE6F0", "#332E45"),
            surfacePop: _brainNeutrals ? "#222222" : pick(roles.surfacePop, gs.matSurfaceContainerHighest, "#E6E0E9", "#3D3655"),
            surfaceDeep: _brainNeutrals ? "#050505" : pick(roles.surfaceDeep, gs.matSurfaceContainerLow, "#F7F2FA", "#1E1B26"),
            surfaceLowest: _brainNeutrals ? "#000000" : pick(roles.surfaceLowest, gs.matSurfaceContainerLowest, "#FFFFFF", "#0F0D13"),
            surfaceVar: _brainNeutrals ? "#292929" : pick(roles.surfaceVar, gs.matSurfaceVariant, "#E7E0EC", "#49454F"),
            colorOnSurface: _brainNeutrals ? "#FFFFFF" : pick(roles.colorOnSurface, gs.matOnSurface, "#1D1B20", "#E6E1E5"),
            colorOnSurfVar: _brainNeutrals ? "#C4C4C4" : pick(roles.colorOnSurfVar, gs.matOnSurfaceVariant, "#49454F", "#CAC4D0"),
            muted: _brainNeutrals ? "#8A8A8A" : pick(roles.muted, gs.matOutline, "#79747E", "#8E8A93"),
            mutedDeep: _brainNeutrals ? "#343434" : pick(roles.mutedDeep, gs.matOutlineVariant, "#CAC4D0", "#49454F"),
            secondaryCont: pick(roles.secondaryCont, gs.matSecondaryContainer, "#E8DEF8", "#4A4458"),
            tertiary: pick(roles.tertiary, gs.matTertiary, "#7D5260", "#EFB8C8"),
            accent: pick(roles.accent, gs.matSecondary, "#625B71", "#CCC2DC"),
            accentAlt: pick(roles.accentAlt, gs.matPrimaryContainer, "#FFD8E4", "#633B48"),
            error: pick(roles.error, gs.matError, "#B3261E", "#F2B8B5"),
            colorOnPrimaryCont: pick(roles.colorOnPrimaryCont, gs.matOnPrimaryContainer, "#21005D", "#EADDFF"),
            colorOnSecondary: pick(roles.colorOnSecondary, gs.matOnSecondary, "#FFFFFF", "#332D41"),
            colorOnSecondaryCont: pick(roles.colorOnSecondaryCont, gs.matOnSecondaryContainer, "#1D192B", "#E8DEF8"),
            colorOnTertiary: pick(roles.colorOnTertiary, gs.matOnTertiary, "#FFFFFF", "#492532"),
            tertiaryCont: pick(roles.tertiaryCont, gs.matTertiaryContainer, "#FFD8E4", "#633B48"),
            colorOnTertiaryCont: pick(roles.colorOnTertiaryCont, gs.matOnTertiaryContainer, "#31111D", "#FFD8E4"),
            colorOnError: pick(roles.colorOnError, gs.matOnError, "#FFFFFF", "#601410"),
            errorCont: pick(roles.errorCont, gs.matErrorContainer, "#F9DEDC", "#8C1D18"),
            colorOnErrorCont: pick(roles.colorOnErrorCont, gs.matOnErrorContainer, "#410E0B", "#F9DEDC"),
            inverseSurface: pick(roles.inverseSurface, gs.matInverseSurface, "#322F35", "#E6E1E5"),
            inverseOnSurface: pick(roles.inverseOnSurface, gs.matInverseOnSurface, "#F5EFF7", "#313033"),
            inversePrimary: pick(roles.inversePrimary, gs.matInversePrimary, "#D0BCFF", "#6750A4"),
            toggleOn: pick(roles.toggleOn, gs.matPrimary, "#6750A4", "#7C4DCC"),
            positive: pick(roles.positive, gs.matTertiary, "#2E7D32", "#A8D8A8"),
            deskPrimary: pick(roles.darkPrimary, gs.matDarkPrimary, "#D0BCFF", "#D0BCFF"),
            deskOnSurface: pick(roles.darkOnSurface, gs.matDarkOnSurface, "#E6E1E5", "#E6E1E5")
        };
        for (var k in o) o[k] = Qt.tint(o[k], "transparent");
        // Minimum HSL-lightness step per container tier, so low-chroma palettes keep nested layers apart
        var dir = _light ? -1 : 1;
        o.surfaceElevated = _stepFrom(o.surface, o.surfaceElevated, dir * (_light ? 0.035 : 0.06));
        o.surfaceHigh = _stepFrom(o.surfaceElevated, o.surfaceHigh, dir * (_light ? 0.04 : 0.065));
        o.surfacePop = _stepFrom(o.surfaceHigh, o.surfacePop, dir * (_light ? 0.05 : 0.075));
        var lo = o.surfaceLowest;
        o.notifBase = _light ? o.secondaryCont : Qt.darker(o.secondaryCont, 1.85);
        o.notifCard = _light ? Qt.tint(o.secondaryCont, Qt.rgba(lo.r, lo.g, lo.b, 0.75))
            : _darkest([o.surface, o.surfaceDeep, o.surfaceElevated, o.surfaceHigh, o.surfacePop, o.surfaceVar, o.secondaryCont]);
        return o;
    }

    property var _from: ({})
    property var _to: ({})
    property real _t: 1
    property NumberAnimation _anim: NumberAnimation {
        target: sp; property: "_t"; from: 0; to: 1
        duration: m3.durDefault
        easing.type: Easing.BezierSpline
        easing.bezierCurve: m3.standardCurve
    }
    on_TargetChanged: Qt.callLater(_retarget)
    on_TChanged: _apply()
    Component.onCompleted: { _to = _target; _from = _to; _apply(); }

    function _retarget() {
        if (instant) {
            _anim.stop();
            _from = _target; _to = _target; _t = 1;
            _apply();
            _instantHold = true;
            _instantTimer.restart();
            return;
        }
        var cur = {}, to = _target;
        for (var k in to) cur[k] = sp[k];
        _from = cur;
        _to = to;
        _anim.stop();
        _t = 0;
        _anim.start();
    }
    function _apply() {
        var t = _t, f = _from, to = _to;
        for (var k in to) {
            var a = f[k] || to[k], b = to[k];
            sp[k] = t >= 1 ? b : Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t);
        }
    }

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
    property color deskPrimary: "#D0BCFF"
    property color deskOnSurface: "#E6E1E5"
    property color notifBase: "#28252F"
    property color notifCard: "#1C1B1F"

    // `c` with its HSL lightness pushed to at least `step` past `ref` (step < 0 = darker), hue/sat kept
    function _stepFrom(ref, c, step) {
        var want = ref.hslLightness + step;
        if (step > 0 ? c.hslLightness >= want : c.hslLightness <= want) return c;
        return Qt.hsla(Math.max(0, c.hslHue), c.hslSaturation, Math.max(0, Math.min(1, want)), 1);
    }
    function _darkest(cands) {
        var best = cands[0], bl = 2;
        for (var i = 0; i < cands.length; i++) {
            var c = cands[i], l = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
            if (l < bl) { bl = l; best = c; }
        }
        return best;
    }
    readonly property color darkestSurface: _darkest([surface, surfaceDeep, surfaceElevated, surfaceHigh, surfacePop, surfaceVar, secondaryCont])
    readonly property color onAccent: (0.2126 * accent.r + 0.7152 * accent.g + 0.0722 * accent.b) > 0.55 ? "#000000" : "#FFFFFF"
    readonly property color textPrimary:   colorOnSurface
    readonly property color textSecondary: colorOnSurfVar
    readonly property color textMuted:     muted

    readonly property int shapeXS: 4
    readonly property int shapeS: 8
    readonly property int shapeM: 12
    readonly property int shapeL: 16
    readonly property int shapeLI: 20
    readonly property int shapeXL: 28
    readonly property int shapeXLI: 32
    readonly property int space1: 4
    readonly property int space2: 8
    readonly property int space3: 12
    readonly property int space4: 16
    readonly property int space5: 20
    readonly property int space6: 24
    readonly property int space8: 32
}
