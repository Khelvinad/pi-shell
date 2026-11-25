.pragma library

function dirOf(p) { return p.substring(0, p.lastIndexOf("/")); }
function dayKey(t) { var d = new Date(t * 1000); return d.getFullYear() * 10000 + d.getMonth() * 100 + d.getDate(); }
function fmtTime(t, h24) { return Qt.formatTime(new Date(t * 1000), h24 ? "HH:mm" : "h:mm AP"); }

function dayLabel(t, lang, tx) {
    var d = new Date(t * 1000), now = new Date();
    var sod = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime() / 1000;
    if (t >= sod) return tx("Hoy", "Today");
    if (t >= sod - 86400) return tx("Ayer", "Yesterday");
    var sameYear = d.getFullYear() === now.getFullYear();
    var loc = Qt.locale(lang === "es" ? "es_MX" : "en_US");
    var f = lang === "es" ? (sameYear ? "ddd d 'de' MMMM" : "ddd d 'de' MMMM 'de' yyyy")
                          : (sameYear ? "ddd, MMMM d" : "ddd, MMMM d, yyyy");
    var s = loc.toString(d, f);
    return s.charAt(0).toUpperCase() + s.substring(1);
}

function fullDate(t, lang, h24) {
    var loc = Qt.locale(lang === "es" ? "es_MX" : "en_US");
    return loc.toString(new Date(t * 1000), lang === "es" ? "d 'de' MMMM 'de' yyyy" : "MMMM d, yyyy") + " · " + fmtTime(t, h24);
}

function inTree(it, dir) { return it.d === dir || it.d.indexOf(dir + "/") === 0; }

function albumItems(al, all, trash) {
    if (!al) return [];
    if (al.kind === "trash") return trash;
    if (al.kind === "videos") return all.filter(function (it) { return it.k === "video"; });
    if (al.kind === "images") return all.filter(function (it) { return it.k === "image"; });
    if (al.kind === "tree") return all.filter(function (it) { return inTree(it, al.dir); });
    return all.filter(function (it) { return it.d === al.dir; });
}

function folderAlbums(all) {
    var dirs = {}, order = [];
    for (var i = 0; i < all.length; i++) {
        var it = all[i], e = dirs[it.d];
        if (!e) { e = dirs[it.d] = { key: "dir:" + it.d, kind: "dir", dir: it.d, title: it.a, count: 0, cover: it, latest: it.m }; order.push(e); }
        e.count++;
    }
    var names = {};
    for (var j = 0; j < order.length; j++) names[order[j].title] = (names[order[j].title] || 0) + 1;
    for (var k = 0; k < order.length; k++) {
        if (names[order[k].title] < 2) continue;
        var par = dirOf(order[k].dir);
        order[k].title = order[k].title + " · " + par.substring(par.lastIndexOf("/") + 1);
    }
    return order.sort(function (a, b) { return b.latest - a.latest; });
}

function kindAlbums(all, tx) {
    var vids = null, imgs = null, nv = 0, ni = 0;
    for (var i = 0; i < all.length; i++) {
        if (all[i].k === "video") { nv++; if (!vids) vids = all[i]; } else { ni++; if (!imgs) imgs = all[i]; }
    }
    return [
        { key: "videos", kind: "videos", title: tx("Vídeos", "Videos"), count: nv, cover: vids, icon: "movie" },
        { key: "images", kind: "images", title: tx("Imágenes", "Images"), count: ni, cover: imgs, icon: "image" }
    ];
}

function pinnedAlbums(all, special, folders) {
    var pins = [
        { k: "screenshots", title: "Screenshots", icon: "screenshot_monitor" },
        { k: "recordings",  title: "Recordings",  icon: "screen_record" },
        { k: "wallpapers",  title: "Wallpapers",  icon: "wallpaper" }
    ], out = [];
    for (var q = 0; q < pins.length; q++) {
        var pd = special[pins[q].k];
        if (!pd) continue;
        for (var r = 0; r < folders.length; r++) if (folders[r].dir === pd) { folders.splice(r, 1); break; }
        var inside = all.filter(function (it) { return inTree(it, pd); });
        out.push({ key: "tree:" + pd, kind: "tree", dir: pd, title: pins[q].title, icon: pins[q].icon,
                   count: inside.length, cover: inside[0] || null, latest: inside.length ? inside[0].m : 0 });
    }
    return out;
}

function buildAlbums(all, trash, special, tx) {
    var folders = folderAlbums(all);
    var out = kindAlbums(all, tx).concat(pinnedAlbums(all, special, folders), folders);
    out.push({ key: "trash", kind: "trash", title: tx("Papelera", "Trash"), count: trash.length,
               cover: trash.length ? trash[0] : null, icon: "delete" });
    return out;
}

function groupRows(list, cols, byDel, labelOf) {
    var out = [], key = -1, row = null;
    for (var i = 0; i < list.length; i++) {
        var it = list[i], t = byDel ? (it.del || it.m) : it.m, k = dayKey(t);
        if (k !== key) {
            key = k;
            out.push({ h: true, label: labelOf(t), first: out.length === 0 });
            row = null;
        }
        if (!row || row.items.length >= cols) { row = { h: false, items: [] }; out.push(row); }
        row.items.push({ it: it, i: i });
    }
    return out;
}

function ratioRect(sw, sh, r) {
    if (r <= 0) return { x: 0, y: 0, w: sw, h: sh };
    var w = sw, h = w / r;
    if (h > sh) { h = sh; w = h * r; }
    return { x: (sw - w) / 2, y: (sh - h) / 2, w: w, h: h };
}
