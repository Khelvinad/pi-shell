.pragma library
// Lyric translation planner: MyMemory a few lines ahead, Google for the rest in one request

var AHEAD_SEC = 40
var AHEAD_MIN = 10
var AHEAD_MAX = 24
var MM_WINDOW = 12
var MM_FIRST = 3
var MM_BATCH = 6
var RETRY_MS = 60000

function items(lines, context) {
    var out = [], prev = "";
    for (var i = 0; i < lines.length; i++) {
        var cur = String(lines[i] && lines[i].s !== undefined ? lines[i].s : lines[i] || "").trim();
        if (!cur || cur === "♪") { prev = ""; out.push(null); continue; }
        var p = context && prev && prev.indexOf("|") < 0 && cur.indexOf("|") < 0 && prev.length + cur.length < 450 ? prev : "";
        out.push([p, cur]);
        prev = cur;
    }
    return out;
}

function fresh(its) {
    var tr = new Array(its.length);
    for (var i = 0; i < its.length; i++) if (!its[i]) tr[i] = "";
    return tr;
}

function pending(tr, its, i) { return its[i] && tr[i] === undefined; }

function aheadEnd(lines, cur, n) {
    var from = Math.max(0, cur), t0 = lines[from] && lines[from].t !== undefined ? lines[from].t : -1, end = from + 1;
    if (t0 >= 0) while (end < n && lines[end] && lines[end].t - t0 <= AHEAD_SEC) end++;
    return Math.min(n, Math.max(from + AHEAD_MIN, Math.min(end, from + AHEAD_MAX)) + 1);
}

function next(tr, its, cur, synced, engine, lines) {
    var n = its.length, out = [], i;
    var start = 0;
    if (synced && cur >= 0) start = Math.max(0, cur - 1);
    else { while (start < n && !pending(tr, its, start)) start++; }
    if (start >= n) start = 0;
    if (engine === "google") {
        for (i = start; i < n; i++) if (pending(tr, its, i)) out.push(i);
        for (i = 0; i < start; i++) if (pending(tr, its, i)) out.push(i);
        return out;
    }
    var end = synced && lines ? aheadEnd(lines, cur, n) : Math.min(n, start + MM_WINDOW);
    var near = false;
    for (i = Math.max(0, cur); i < Math.min(n, Math.max(0, cur) + 2); i++) if (pending(tr, its, i)) near = true;
    var batch = near ? MM_FIRST : MM_BATCH;
    for (i = start; i < end && out.length < batch; i++) if (pending(tr, its, i)) out.push(i);
    return out;
}

function merge(tr, idx, res) {
    var t = tr.slice();
    for (var k = 0; k < idx.length; k++) if (res[k] !== undefined) t[idx[k]] = res[k];
    return t;
}
