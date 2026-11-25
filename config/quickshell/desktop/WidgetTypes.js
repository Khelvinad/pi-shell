.pragma library
// Desktop widget registry: state-property and widget-root names per widget type

var stems = {
    music: "music", weather: "weather", clock: "clock|Desktop", calendar: "cal|Desktop",
    clockDetail: "clockDetail", weatherDetail: "weatherDetail",
    cpu: "cpu", ram: "ram", disk: "disk", sys: "sys", gpu: "gpu", charge: "charge",
    date: "date", bigtime: "bigTime", digiclock: "digiClock", mediapill: "mediaPill", countdown: "countdown",
    wpills: "weatherPills", lyrcard: "lyricsCard", lyrline: "lyricsLine", lyrbubble: "lyricsBubble", lyrplain: "lyricsPlain"
};
var types = Object.keys(stems);
var gridOrder = ["music", "clock", "calendar", "weather", "clockDetail", "weatherDetail",
    "cpu", "ram", "disk", "sys", "gpu", "charge", "date", "bigtime", "digiclock", "mediapill", "countdown",
    "wpills", "lyrcard", "lyrline", "lyrbubble", "lyrplain"];
var pickerOrder = ["music", "mediapill", "weather", "weatherDetail", "wpills", "clock", "clockDetail",
    "bigtime", "digiclock", "calendar", "date", "countdown", "lyrcard", "lyrline", "lyrbubble", "lyrplain",
    "cpu", "ram", "disk", "gpu", "sys", "charge"];
var resizable = ["music", "clockDetail", "weatherDetail", "digiclock", "lyrplain"];

function name(type, mid) {
    var s = stems[type];
    if (!s) return "";
    var p = s.split("|");
    return p[0] + mid + (p[1] || "");
}
function prop(type, field) {
    var sized = resizable.indexOf(type) >= 0;
    if (field === "Scale" ? sized : (field === "W" || field === "H") && !sized) return "";
    return name(type, "Widget" + field);
}
function rootName(type) { return name(type, "WidgetRoot"); }
