import QtQuick

// Stand-in globalState: what theme/ and ui/ read + lockscreen look, from users/<name>/theme.json
QtObject {
    property string colorMode: "dark"
    property string motionScheme: "expressive"
    property real   m3Speed: 1.0
    property real   m3Bounce: 1.0
    property string m3AccentShape: "Cookie9Sided"
    property real   m3CornerScale: 1.0
    property real   m3CornerControls: 1.0
    property real   m3CornerBar: 1.0
    property real   m3CornerPanels: 1.0
    property real   m3CornerWidgets: 1.0
    property real   m3CornerLock: 1.0
    property bool   m3SwitchIcons: true
    property bool   m3Wavy: true
    property real   m3ProgressThickness: 4
    property real   m3SliderScale: 1.0
    property bool   m3Emphasis: true
    property bool   glassMode: false
    property string fontPrimary: "Google Sans"
    property string fontSecondary: "Google Sans"
    property real   fontScale: 1.0
    property string language: "en"
    property bool   clockFormat24h: false
    property string lockClockStyle: "gear"
    property bool   lockClockShowHands: true
    property bool   lockClockShowNumbers: false
    property real   lockClockScale: 1.0
    property string lockClockFont: "Google Sans"
    property real   lockClockFontScale: 1.0
    property string lockLayout: "vertical"
    property real   lockBlurLevel: 1.0

    // ShellPalette reads these: the exported palette is already resolved, so it's a "preset"
    readonly property string paletteSource: "preset"
    readonly property bool presetApplyQuickshell: true
    readonly property bool walLoaded: false

    // defaults captured at startup, restored for users that never exported a theme
    property var _defaults: null
    Component.onCompleted: { var d = {}; for (var k in this) if (typeof this[k] !== "function" && k[0] !== "_" && k !== "objectName") { var v = this[k]; d[k] = (typeof v === "object" && v !== null) ? String(v) : v; } _defaults = d; }  // String(): color reads are live references in Qt 6
    function reset() { if (_defaults) for (var k in _defaults) { try { this[k] = _defaults[k]; } catch (e) {} } }
    function apply(g) {
        if (!g || typeof g !== "object") return;
        for (var k in g) {
            if (!(k in this) || k === "paletteSource" || k === "presetApplyQuickshell" || k === "walLoaded") continue;
            if (typeof g[k] === typeof this[k]) this[k] = g[k];
        }
    }
}
