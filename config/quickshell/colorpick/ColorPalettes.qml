import QtQuick
import Quickshell
import Quickshell.Io
import "ColorMath.js" as CM

// Editor color and the user's own preset seeds, merged into globalState.presetPalettes (color-palettes.json)
Item {
    id: store
    property var customSeeds: []
    property real hue: 0.6
    property real sat: 0.7
    property real val: 0.9
    property bool loaded: false
    readonly property string current: CM.hsvToHex(hue, sat, val)

    function keyOf(hex) { return "custom_" + hex.substr(1).toLowerCase(); }
    function setHsv(h, s, v) { hue = ((h % 1) + 1) % 1; sat = CM.clamp01(s); val = CM.clamp01(v); persist(); }
    function setHex(hex) {
        var n = CM.normHex(hex);
        if (n === "") return false;
        var o = CM.hexToHsv(n);
        if (o.s > 0 && o.v > 0) hue = o.h;
        if (o.v > 0) sat = o.s;
        val = o.v;
        persist();
        return true;
    }

    function addPreset(hex) {
        var n = CM.normHex(hex);
        if (n === "") return "";
        if (customSeeds.indexOf(n) < 0) customSeeds = customSeeds.concat([n]);
        _sync();
        persist();
        return keyOf(n);
    }
    function removePreset(key) {
        customSeeds = customSeeds.filter(function (h) { return keyOf(h) !== key; });
        _sync();
        persist();
        if (globalState.presetPaletteKey === key) setPresetPalette(globalState.presetPalettes[0].key);
    }

    function _entry(hex) {
        var c = Qt.color(hex);
        return { key: keyOf(hex), name: hex, hue: Math.max(0, c.hslHue) * 360, sat: Math.max(0, c.hslSaturation), seed: hex, custom: true };
    }
    function _sync() {
        var base = globalState.presetPalettes.filter(function (p) { return !p.custom; });
        globalState.presetPalettes = base.concat(customSeeds.map(_entry));
    }
    function persist() { if (loaded) saveDebounce.restart(); }

    function _load() {
        try {
            var t = file.text();
            var d = t && t.trim() ? JSON.parse(t) : {};
            var seeds = Array.isArray(d.custom) ? d.custom : [];
            (d.palettes || []).forEach(function (p) { seeds = seeds.concat(p.colors || []); });
            customSeeds = seeds.map(CM.normHex).filter(function (h, i, a) { return h !== "" && a.indexOf(h) === i; });
            if (typeof d.current === "string") setHex(d.current);
        } catch (e) { console.warn("[colorpick] color-palettes.json unreadable:", e); }
        _sync();
        loaded = true;
    }

    Timer {
        id: saveDebounce
        interval: 400
        onTriggered: file.setText(JSON.stringify({ version: 2, current: store.current, custom: store.customSeeds }, null, 1))
    }

    FileView {
        id: file
        path: Quickshell.shellDir + "/color-palettes.json"
        blockLoading: true
        atomicWrites: true
        printErrors: false
    }
    Component.onCompleted: _load()
}
