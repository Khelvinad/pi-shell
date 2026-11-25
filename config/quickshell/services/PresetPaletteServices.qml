import QtQuick
import Quickshell
import Quickshell.Io

// Preset palette exports for kitty, terminal sequences and cava
KeyboardBindsServices {
    Connections {
        target: presetMatugen
        function onSchemeReady() { if (presetMatugen.pendingApply) applyPresetKittyColors(); }
    }

    function hslToHex(h, s, l) {
        h = ((h % 360) + 360) % 360 / 360;
        s = Math.max(0, Math.min(1, s));
        l = Math.max(0, Math.min(1, l));
        function hue2rgb(p, q, t) {
            if (t < 0) t += 1;
            if (t > 1) t -= 1;
            if (t < 1/6) return p + (q - p) * 6 * t;
            if (t < 1/2) return q;
            if (t < 2/3) return p + (q - p) * (2/3 - t) * 6;
            return p;
        }
        var r, g, b;
        if (s === 0) { r = g = b = l; }
        else {
            var q = l < 0.5 ? l * (1 + s) : l + s - l * s;
            var p = 2 * l - q;
            r = hue2rgb(p, q, h + 1/3);
            g = hue2rgb(p, q, h);
            b = hue2rgb(p, q, h - 1/3);
        }
        function toHex(x) { var v = Math.round(x * 255).toString(16); return v.length === 1 ? "0" + v : v; }
        return "#" + toHex(r) + toHex(g) + toHex(b);
    }

    function _mat(group, role, mode) {
        var d = presetMatugen.scheme, r = d && d[group] ? d[group][role] : null;
        var v = r ? (r[mode] || r["default"]) : null;
        return v && v.color ? v.color : "";
    }

    function presetKittyStops() {
        var d = presetMatugen.scheme;
        if (d && d.palettes && d.palettes.primary) {
            return [5, 10, 15, 20, 25, 30, 35, 40, 50, 60, 70, 80, 90, 95].map(function (t) {
                return d.palettes.primary[String(t)].color;
            });
        }
        var seed = presetRoles._seed();
        var sat = Math.min(seed.sat, 0.55);
        var stops = [];
        for (var i = 0; i < 14; i++) stops.push(hslToHex(seed.hue, sat, 0.08 + (i / 13) * 0.84));
        return stops;
    }

    function presetTermColors() {
        var mode = globalState.colorMode === "light" ? "light" : "dark";
        if (presetMatugen.ready) {
            var P = presetMatugen.scheme.palettes, dk = mode === "dark";
            var tones = dk ? [["neutral", 20], ["primary", 50], ["secondary", 60], ["primary", 80], ["primary", 60], ["secondary", 70], ["primary", 70], ["neutral", 90],
                              ["neutral_variant", 50], ["primary", 60], ["secondary", 70], ["primary", 90], ["primary", 70], ["secondary", 80], ["primary", 80], ["neutral", 99]]
                           : [["neutral", 10], ["primary", 50], ["secondary", 40], ["primary", 30], ["primary", 40], ["secondary", 30], ["primary", 35], ["neutral", 80],
                              ["neutral_variant", 50], ["primary", 40], ["secondary", 30], ["primary", 20], ["primary", 30], ["secondary", 20], ["primary", 25], ["neutral", 95]];
            return { bg: _mat("colors", "background", mode), fg: _mat("colors", "on_background", mode),
                     cursor: _mat("colors", "primary", mode), cursorText: _mat("colors", "on_primary", mode),
                     selBg: _mat("colors", "primary_container", mode), selFg: _mat("colors", "on_primary_container", mode),
                     ansi: tones.map(function (t) { return P[t[0]][String(t[1])].color; }) };
        }
        var st = presetKittyStops(), light = mode === "light";
        var bg = light ? st[13] : st[0], fg = light ? st[0] : st[13];
        return { bg: bg, fg: fg, cursor: fg, cursorText: bg, selBg: st[6], selFg: fg,
                 ansi: [0, 2, 3, 4, 5, 6, 7, 9, 1, 3, 4, 5, 6, 7, 8, 13].map(function (i) { return st[i]; }) };
    }

    function buildPresetKittyConf() {
        var t = presetTermColors();
        var lines = ["background " + t.bg, "foreground " + t.fg, "cursor " + t.cursor,
                     "cursor_text_color " + t.cursorText, "selection_background " + t.selBg,
                     "selection_foreground " + t.selFg];
        for (var i = 0; i < 16; i++) lines.push("color" + i + " " + t.ansi[i]);
        return lines.join("\n") + "\n";
    }

    function buildPresetSequences() {
        var t = presetTermColors();
        var ESC = "\u001b";
        function osc(code, val) { return ESC + "]" + code + ";" + val + ESC + "\\"; }
        var out = osc("10", t.fg) + osc("11", t.bg) + osc("12", t.cursor);
        for (var i = 0; i < 16; i++) out += osc("4;" + i, t.ansi[i]);
        return out + "\n";
    }

    function buildPresetCavaSed() {
        var stops = presetKittyStops();
        var c1 = stops[13];
        var c2 = stops[9];
        var c3 = stops[4];
        var c0 = presetTermColors().bg;
        return (
        "if [ -f \"$HOME/.config/cava/config\" ]; then\n" +
        "  sed -i \"s/^gradient = .*/gradient = 1/\" \"$HOME/.config/cava/config\"\n" +
        "  sed -i \"s/^gradient_count = .*/gradient_count = 3/\" \"$HOME/.config/cava/config\"\n" +
        "  sed -i \"s/^gradient_color_1 = .*/gradient_color_1 = '" + c1 + "'/\" \"$HOME/.config/cava/config\"\n" +
        "  sed -i \"s/^gradient_color_2 = .*/gradient_color_2 = '" + c2 + "'/\" \"$HOME/.config/cava/config\"\n" +
        "  sed -i \"s/^gradient_color_3 = .*/gradient_color_3 = '" + c3 + "'/\" \"$HOME/.config/cava/config\"\n" +
        "  sed -i \"s/^background = .*/background = '" + c0 + "'/\" \"$HOME/.config/cava/config\"\n" +
        "  pkill -USR1 cava 2>/dev/null\n" +
        "fi\n"
        );
    }

    function applyPresetCavaColors() {
        wpScriptSaver._doSave("#!/bin/bash\n" + buildAccentSyncSnippet());
    }

    function applyPresetKittyColors() {
        if (globalState.paletteSource !== "preset") return;
        if (!presetMatugen.settled()) { presetMatugen.pendingApply = true; return; }
        presetMatugen.pendingApply = false;
        var script = "#!/bin/bash\n" +
        (globalState.presetApplyKitty ? buildPresetKittyApplyBash() : "") +
        buildAccentSyncSnippet();
        wpScriptSaver._doSave(script);
    }

    function buildPresetKittyApplyBash() {
        var conf = buildPresetKittyConf();
        var seq = buildPresetSequences();
        return (
        "LOG=\"$HOME/.cache/wal/kitty-preset-debug.log\"\n" +
        "mkdir -p \"$HOME/.cache/wal\"\n" +
        "{\n" +
        "  echo \"---- $(date) applyPresetKittyColors ----\"\n" +
        "  cat > \"$HOME/.cache/wal/colors-kitty.conf\" << 'IRIDUM_KITTY_EOF'\n" +
        conf +
        "IRIDUM_KITTY_EOF\n" +
        "  cat > \"$HOME/.cache/wal/sequences\" << 'IRIDUM_SEQ_EOF'\n" +
        seq +
        "IRIDUM_SEQ_EOF\n" +
        "  echo \"conf + sequences escritos, primeras lineas de conf:\"\n" +
        "  head -n 3 \"$HOME/.cache/wal/colors-kitty.conf\"\n" +
        "} >> \"$LOG\" 2>&1\n" +
        kittyReloadBash
        );
    }
}
