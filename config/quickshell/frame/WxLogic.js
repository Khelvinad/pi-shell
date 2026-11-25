.pragma library
// Weather bulge helpers: condition → icon / hero shape, wttr.in time formatting

// wttr.in English description → category
function cat(desc) {
    var d = (desc || "").toLowerCase();
    if (d.indexOf("thunder") >= 0) return "storm";
    if (/snow|sleet|ice|blizzard/.test(d)) return "snow";
    if (/rain|drizzle|shower/.test(d)) return "rain";
    if (/fog|mist|haze|smok|dust/.test(d)) return "fog";
    if (d.indexOf("partly") >= 0) return "partly";
    if (/overcast|cloudy/.test(d)) return "cloudy";
    if (/clear|sunny/.test(d)) return "clear";
    return d === "" ? "none" : "partly";
}

// Material Symbols codepoints
function icon(c, night) {
    switch (c) {
        case "storm":  return "";
        case "snow":   return "";
        case "rain":   return "";
        case "fog":    return "";
        case "partly": return night ? "" : "";
        case "cloudy": return "";
        case "clear":  return night ? "" : "";
    }
    return "";
}

// M3 Expressive library shape that "feels" like the condition (theme/M3Shapes names)
function shape(c, night) {
    switch (c) {
        case "storm":  return "Burst";
        case "snow":   return "Flower";
        case "rain":   return "Cookie12Sided";
        case "fog":    return "Ghostish";
        case "partly": return night ? "Cookie7Sided" : "Sunny";
        case "cloudy": return "Puffy";
        case "clear":  return night ? "Cookie9Sided" : "VerySunny";
    }
    return "Cookie9Sided";
}

// "primary" | "secondary" | "tertiary" | "error" container family for the hero
function tone(c, night) {
    if (c === "clear") return night ? "secondary" : "tertiary";
    if (c === "storm") return "error";
    if (c === "rain" || c === "partly") return "primary";
    return "secondary";
}

function isNightHour(h) { return h >= 19 || h < 6; }

// wttr hourly "time" (0, 300 … 2100)
function hourText(t, h24) {
    var h = Math.floor(t / 100);
    if (h24) return (h < 10 ? "0" : "") + h + ":00";
    return (h % 12 === 0 ? 12 : h % 12) + (h < 12 ? " AM" : " PM");
}

// "06:44 AM" → minutes since midnight (-1 if unknown)
function minutes(s) {
    var m = /(\d+):(\d+)\s*(AM|PM)?/i.exec(s || "");
    if (!m) return -1;
    var h = parseInt(m[1]);
    if (m[3]) h = h % 12 + (m[3].toUpperCase() === "PM" ? 12 : 0);
    return h * 60 + parseInt(m[2]);
}

function clockText(mins, h24) {
    if (mins < 0) return "—";
    var h = Math.floor(mins / 60), mm = mins % 60;
    var m2 = (mm < 10 ? "0" : "") + mm;
    if (h24) return (h < 10 ? "0" : "") + h + ":" + m2;
    return (h % 12 === 0 ? 12 : h % 12) + ":" + m2 + (h < 12 ? " AM" : " PM");
}

function uvKey(v) {
    var n = parseFloat(v);
    if (isNaN(n)) return "";
    return n <= 2 ? "low" : n <= 5 ? "moderate" : n <= 7 ? "high" : n <= 10 ? "very_high" : "extreme";
}

// 16-point compass → degrees (direction the wind comes FROM)
function dirDeg(p) {
    var pts = ["N","NNE","NE","ENE","E","ESE","SE","SSE","S","SSW","SW","WSW","W","WNW","NW","NNW"];
    var i = pts.indexOf((p || "").toUpperCase());
    return i < 0 ? 0 : i * 22.5;
}

function clamp01(x) { return Math.max(0, Math.min(1, x)); }
