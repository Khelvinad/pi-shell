.pragma library

function clamp01(x) { return Math.max(0, Math.min(1, x)); }

function byteHex(n) {
    var s = Math.round(Math.max(0, Math.min(255, n))).toString(16).toUpperCase();
    return s.length < 2 ? "0" + s : s;
}

function rgbToHex(r, g, b) { return "#" + byteHex(r) + byteHex(g) + byteHex(b); }

// "#abc", "abc", "#AABBCC" or "aabbcc" -> "#AABBCC"; "" when invalid
function normHex(text) {
    var t = String(text || "").trim().replace(/^#/, "");
    if (/^[0-9a-fA-F]{3}$/.test(t)) t = t[0] + t[0] + t[1] + t[1] + t[2] + t[2];
    return /^[0-9a-fA-F]{6}$/.test(t) ? "#" + t.toUpperCase() : "";
}

function hexToRgb(hex) {
    var h = normHex(hex) || "#000000";
    return { r: parseInt(h.substr(1, 2), 16), g: parseInt(h.substr(3, 2), 16), b: parseInt(h.substr(5, 2), 16) };
}

function rgbText(hex) {
    var c = hexToRgb(hex);
    return c.r + ", " + c.g + ", " + c.b;
}

function hsvToHex(h, s, v) {
    h = ((h % 1) + 1) % 1; s = clamp01(s); v = clamp01(v);
    var i = Math.floor(h * 6), f = h * 6 - i;
    var p = v * (1 - s), q = v * (1 - f * s), t = v * (1 - (1 - f) * s);
    var rgb = [[v, t, p], [q, v, p], [p, v, t], [p, q, v], [t, p, v], [v, p, q]][i % 6];
    return rgbToHex(rgb[0] * 255, rgb[1] * 255, rgb[2] * 255);
}

function hexToHsv(hex) {
    var c = hexToRgb(hex), r = c.r / 255, g = c.g / 255, b = c.b / 255;
    var mx = Math.max(r, g, b), mn = Math.min(r, g, b), d = mx - mn, h = 0;
    if (d > 0) {
        if (mx === r) h = ((g - b) / d) % 6;
        else if (mx === g) h = (b - r) / d + 2;
        else h = (r - g) / d + 4;
        h = ((h / 6) + 1) % 1;
    }
    return { h: h, s: mx > 0 ? d / mx : 0, v: mx };
}

function inkOn(hex) {
    var c = hexToRgb(hex);
    return (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) > 150 ? "#1A1A1A" : "#F5F5F5";
}

function harmonies(h, s, v) {
    function at(deg) { return hsvToHex(h + deg / 360, s, v); }
    return [
        { key: "cp_h_comp",   colors: [at(180)] },
        { key: "cp_h_analog", colors: [at(-30), at(30)] },
        { key: "cp_h_triad",  colors: [at(120), at(240)] },
        { key: "cp_h_split",  colors: [at(150), at(210)] }
    ];
}
