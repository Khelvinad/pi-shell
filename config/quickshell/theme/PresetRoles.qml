import QtQuick

// Preset color roles: matugen scheme of the seed (same roles as the wallpaper path), HSL fallback until it loads
QtObject {
    property QtObject gs
    property var scheme: null
    readonly property bool _light: gs.colorMode === "light"
    readonly property string _mode: _light ? "light" : "dark"
    function _seed() {
      var list = gs.presetPalettes;
      for (var i = 0; i < list.length; i++) {
        if (list[i].key === gs.presetPaletteKey) return list[i];
      }
      return list[0];
    }
    readonly property var _s: _seed()
    readonly property string seedHex: seedOf(_s)
    function seedOf(p) { return p.seed ? String(p.seed).toLowerCase() : String(hsl(p.hue, p.sat, 0.55)); }
    function hsl(h, s, l) { return Qt.hsla(((h % 360) + 360) % 360 / 360, Math.max(0, Math.min(1, s)), Math.max(0, Math.min(1, l)), 1); }
    function m(role, fallback, mode) {
      var r = scheme && scheme.colors ? scheme.colors[role] : null;
      var v = r ? (r[mode || _mode] || r["default"]) : null;
      return v && v.color ? v.color : fallback;
    }

    property color primary:         m("primary", hsl(_s.hue, _s.sat, _light ? 0.42 : 0.78))
    property color colorOnPrimary:  m("on_primary", hsl(_s.hue, _s.sat * 0.3, _light ? 0.99 : 0.14))
    property color primaryCont:     m("primary_container", hsl(_s.hue, _s.sat * 0.7, _light ? 0.90 : 0.32))
    property color surface:         m("surface", hsl(_s.hue, _s.sat * 0.30, _light ? 0.985 : 0.075))
    property color surfaceElevated: m("surface_container", hsl(_s.hue, _s.sat * 0.32, _light ? 0.955 : 0.120))
    property color surfaceHigh:     m("surface_container_high", hsl(_s.hue, _s.sat * 0.34, _light ? 0.930 : 0.160))
    property color surfacePop:      m("surface_container_highest", hsl(_s.hue, _s.sat * 0.36, _light ? 0.900 : 0.200))
    property color surfaceDeep:     m("surface_container_low", hsl(_s.hue, _s.sat * 0.28, _light ? 0.965 : 0.050))
    property color surfaceLowest:   m("surface_container_lowest", hsl(_s.hue, _s.sat * 0.24, _light ? 1.000 : 0.035))
    property color surfaceVar:      m("surface_variant", hsl(_s.hue, _s.sat * 0.40, _light ? 0.900 : 0.260))
    property color colorOnSurface:  m("on_surface", hsl(_s.hue, _s.sat * 0.10, _light ? 0.110 : 0.940))
    property color colorOnSurfVar:  m("on_surface_variant", hsl(_s.hue, _s.sat * 0.18, _light ? 0.300 : 0.800))
    property color muted:           m("outline", hsl(_s.hue, _s.sat * 0.14, _light ? 0.470 : 0.600))
    property color mutedDeep:       m("outline_variant", hsl(_s.hue, _s.sat * 0.20, _light ? 0.800 : 0.340))
    property color secondaryCont:   m("secondary_container", hsl(_s.hue, _s.sat * 0.55, _light ? 0.88 : 0.30))
    property color tertiary:        m("tertiary", hsl(_s.hue, _s.sat * 0.70, _light ? 0.45 : 0.78))
    property color accent:          m("secondary", hsl(_s.hue, _s.sat * 0.50, _light ? 0.38 : 0.78))
    property color accentAlt:       m("primary_container", hsl(_s.hue, _s.sat * 0.60, _light ? 0.88 : 0.30))
    property color error:           m("error", _light ? "#B3261E" : "#F2B8B5")
    property color toggleOn:        primary
    property color positive:        m("tertiary", _light ? "#2E7D32" : "#A8D8A8")
    property color darkPrimary:     m("primary", hsl(_s.hue, _s.sat, 0.78), "dark")
    property color darkOnSurface:   m("on_surface", hsl(_s.hue, _s.sat * 0.10, 0.940), "dark")
    property color colorOnPrimaryCont:   m("on_primary_container", hsl(_s.hue, _s.sat * 0.70, _light ? 0.12 : 0.90))
    property color colorOnSecondary:     m("on_secondary", hsl(_s.hue, _s.sat * 0.30, _light ? 0.99 : 0.16))
    property color colorOnSecondaryCont: m("on_secondary_container", hsl(_s.hue, _s.sat * 0.50, _light ? 0.14 : 0.90))
    property color colorOnTertiary:      m("on_tertiary", hsl(_s.hue, _s.sat * 0.30, _light ? 0.99 : 0.16))
    property color tertiaryCont:    m("tertiary_container", hsl(_s.hue, _s.sat * 0.62, _light ? 0.86 : 0.34))
    property color colorOnTertiaryCont:  m("on_tertiary_container", hsl(_s.hue, _s.sat * 0.60, _light ? 0.14 : 0.92))
    property color colorOnError:         m("on_error", _light ? "#FFFFFF" : "#601410")
    property color errorCont:       m("error_container", _light ? "#F9DEDC" : "#8C1D18")
    property color colorOnErrorCont:     m("on_error_container", _light ? "#410E0B" : "#F9DEDC")
    property color inverseSurface:  m("inverse_surface", hsl(_s.hue, _s.sat * 0.10, _light ? 0.19 : 0.90))
    property color inverseOnSurface: m("inverse_on_surface", hsl(_s.hue, _s.sat * 0.10, _light ? 0.95 : 0.19))
    property color inversePrimary:  m("inverse_primary", hsl(_s.hue, _s.sat, _light ? 0.80 : 0.40))
}
