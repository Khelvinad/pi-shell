.pragma library
// Decides whether something should hold back the idle action; returns a reason key or ""

function norm(s) { return String(s || "").toLowerCase().replace(/[^a-z0-9]/g, ""); }

function related(a, b) {
    a = norm(a); b = norm(b);
    return a.length > 1 && b.length > 1 && (a.indexOf(b) >= 0 || b.indexOf(a) >= 0);
}

function playsIn(win, s) {
    for (var i = 0; i < s.players.length; i++)
        if (related(s.players[i], win.cls)) return true;
    for (var j = 0; j < s.streams.length; j++) {
        var st = s.streams[j];
        if ((st.pid && st.pid === win.pid) || related(st.bin, win.cls) || related(st.name, win.cls)) return true;
    }
    return false;
}

function fullscreenMedia(s) {
    for (var i = 0; i < s.fullscreen.length; i++)
        if (playsIn(s.fullscreen[i], s)) return true;
    return false;
}

function anyMedia(s, st) { return st.shellMusic || s.players.length > 0 || s.streams.length > 0; }

function blocker(s, st) {
    if (st.recording) return "recording";
    if (st.call) return "call";
    if (st.padRecent) return "gamepad";
    if (st.respectInhibitors && s.inhibitors.length > 0) return "inhibitor";
    var fs = fullscreenMedia(s);
    if (fs && st.fullscreenBlock) return "fullscreen";
    if (fs || anyMedia(s, st)) {
        if (st.windowedMedia === "block") return "media";
        if (st.windowedMedia === "lock" && st.action !== "lock") return "media";
    }
    if (st.action !== "lock" && s.pacman) return "updates";
    return "";
}

function summary(s, reason, shellMusic) {
    var media = s.players.slice();
    for (var i = 0; i < s.streams.length; i++) media.push(s.streams[i].name || s.streams[i].bin || "audio");
    if (shellMusic) media.push("Quickshell");
    var seen = {};
    media = media.filter(function (m) { var k = norm(m); if (seen[k]) return false; seen[k] = true; return true; });
    return { reason: reason, fullscreen: s.fullscreen.map(function (w) { return w.cls; }), media: media,
             inhibitors: s.inhibitors, pacman: s.pacman };
}
