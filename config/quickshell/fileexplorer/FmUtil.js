.pragma library

function stemLen(n, isDir) {
    if (isDir) return n.length;
    var low = n.toLowerCase();
    var multi = [".tar.gz", ".tar.xz", ".tar.bz2", ".tar.zst"];
    for (var i = 0; i < multi.length; i++)
        if (low.length > multi[i].length && low.endsWith(multi[i])) return n.length - multi[i].length;
    var k = n.lastIndexOf(".");
    return k > 0 ? k : n.length;
}

function urlToPath(u) {
    var s = u.toString();
    if (s.indexOf("file://") !== 0) return "";
    s = s.substring(7);
    if (s.charAt(0) !== "/") s = s.substring(s.indexOf("/"));
    try { return decodeURIComponent(s); } catch (e) { return s; }
}

function globRx(g) {
    var s = "^";
    for (var i = 0; i < g.length; i++) {
        var c = g.charAt(i);
        if (c === "*") s += ".*";
        else if (c === "?") s += ".";
        else if (c === "[") {
            var j = g.indexOf("]", i + 1);
            if (j < 0) { s += "\\["; continue; }
            s += "[" + g.substring(i + 1, j).replace(/\\/g, "\\\\") + "]";
            i = j;
        } else s += c.replace(/[.+^${}()|\\\]\/]/g, "\\$&");
    }
    try { return new RegExp(s + "$"); } catch (e) { return null; }
}

function _nk(e) {
    if (e._nk === undefined) e._nk = e.n.toLowerCase().match(/(\d+|\D+)/g) || [];
    return e._nk;
}

function natCmp(x, y) {
    var a = _nk(x), b = _nk(y);
    var n = Math.min(a.length, b.length);
    for (var i = 0; i < n; i++) {
        var p = a[i], q = b[i];
        if (p === q) continue;
        var pd = p.charCodeAt(0) >= 48 && p.charCodeAt(0) <= 57;
        var qd = q.charCodeAt(0) >= 48 && q.charCodeAt(0) <= 57;
        if (pd && qd) { var d = parseInt(p, 10) - parseInt(q, 10); if (d !== 0) return d; }
        return p.localeCompare(q);
    }
    return a.length - b.length;
}

function nameSorter(x, y) { return natCmp(x, y); }

function isImage(e) { return !!e && !e.d && e.c === "image" && ["heic", "heif", "jxl", "tif", "tiff"].indexOf(e.e) < 0 && e.s < 80000000; }

function inside(child, parent) { return child === parent || child.indexOf(parent === "/" ? "/" : parent + "/") === 0; }

function isAudioFile(p) { return /\.(mp3|flac|m4a|aac|alac|ogg|oga|opus|wav|aiff?|wma|ape|wv|m3u8?)$/i.test(p); }

function sorter(foldersFirst, sortAsc, sortKey, trash) {
    var k = sortKey, asc = sortAsc ? 1 : -1, ff = foldersFirst;
    return function (x, y) {
        if (ff && x.d !== y.d) return x.d ? -1 : 1;
        var r = 0;
        if (k === "size") r = (x.d && y.d) ? ((x.k || 0) - (y.k || 0)) : (x.s - y.s);
        else if (k === "mtime") r = trash ? ((x.del || x.m) - (y.del || y.m)) : (x.m - y.m);
        else if (k === "type") r = (x.e || "").localeCompare(y.e || "") || x.c.localeCompare(y.c);
        if (r === 0) r = natCmp(x, y);
        return r * asc;
    };
}
