.pragma library
// Audio output helpers for the media bulge Sound page

function icon(kind) {
    return ({ bluetooth: "bluetooth", hdmi: "tv", headphones: "headphones", usb: "usb" })[kind] || "speaker";
}

// the entry that is playing now: default sink, and its active port when the sink has several
function current(outputs, def) {
    for (var i = 0; i < outputs.length; i++) {
        var o = outputs[i];
        if (o.sink === def && o.activePort) return o;
    }
    return null;
}

function isCurrent(o, def) { return o.sink === def && o.activePort; }
