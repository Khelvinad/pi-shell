.pragma library

function byName(a, b) {
    var na = a.name.toLowerCase(), nb = b.name.toLowerCase();
    return na < nb ? -1 : (na > nb ? 1 : 0);
}

function sortByUsage(list, usage) {
    return list.sort(function (a, b) {
        var ua = usage(a), ub = usage(b);
        if (ub !== ua) return ub - ua;
        return a.name.toLowerCase() < b.name.toLowerCase() ? -1 : 1;
    });
}

function _pushBlock(out, label, glyph, items) {
    if (items.length === 0) return;
    out.push({ isHeader: true, inBlock: true, blockFirst: true, blockLast: false,
        name: label, icon: "", glyph: glyph });
    for (var bi = 0; bi < items.length; bi++) {
        out.push(Object.assign({}, items[bi], {
            inBlock: true, blockFirst: false, segFirst: bi === 0, blockLast: bi === items.length - 1
        }));
    }
}

function blocks(all, systemApps, apps, usage, labels) {
    var used = [];
    for (var i = 0; i < all.length && used.length < 6; i++)
        if (usage(all[i]) > 0) used.push(all[i]);
    var out = [];
    _pushBlock(out, labels[0], "", used);
    _pushBlock(out, labels[1], "", systemApps.slice().sort(byName));
    _pushBlock(out, labels[2], "", apps.slice().sort(byName));
    return out;
}

// Levenshtein that gives up once the distance must exceed cap (then returns cap + 1)
function _boundedLevenshtein(a, b, cap) {
    var prev = [], cur = [], m = a.length, n = b.length;
    for (var j = 0; j <= n; j++) prev[j] = j;
    for (var i = 1; i <= m; i++) {
        cur[0] = i;
        var rowMin = i;
        for (j = 1; j <= n; j++) {
            var d = a[i-1] === b[j-1] ? prev[j-1] : 1 + Math.min(prev[j], cur[j-1], prev[j-1]);
            cur[j] = d;
            if (d < rowMin) rowMin = d;
        }
        if (rowMin > cap) return cap + 1;
        var t = prev; prev = cur; cur = t;
    }
    return prev[n] > cap ? cap + 1 : prev[n];
}

function _typoScore(n, q) {
    var maxDist = q.length <= 4 ? 1 : q.length <= 7 ? 2 : 3;
    var missing = 0;
    for (var c = 0; c < q.length; c++)
        if (n.indexOf(q[c]) < 0 && ++missing > maxDist) return -1;
    var best = maxDist + 1, wlen = q.length;
    for (var start = 0; best > 0 && start <= n.length - Math.max(1, wlen - 2); start++) {
        var dist = _boundedLevenshtein(q, n.substr(start, wlen + 2), best - 1);
        if (dist < best) best = dist;
    }
    return best <= maxDist ? 100 - best * 30 : -1;
}

function fuzzyScore(name, q) {
    var n = name.toLowerCase();
    if (n === q) return 1000;
    if (n.indexOf(q) >= 0) return 500 + (100 - n.indexOf(q));
    var initials = n.split(/[\s\-_]/).map(function (w) { return w.charAt(0); }).join('');
    if (initials.indexOf(q) >= 0) return 300;
    var qi = 0;
    for (var ni = 0; ni < n.length && qi < q.length; ni++)
        if (n[ni] === q[qi]) qi++;
    if (qi === q.length) return 200 - (n.length - q.length);
    return q.length >= 3 ? _typoScore(n, q) : -1;
}

function rank(all, q) {
    var scored = [];
    for (var i = 0; i < all.length; i++) {
        var s = fuzzyScore(all[i].name, q);
        var kws = all[i].keywords || [];
        for (var k = 0; k < kws.length; k++) {
            var ks = fuzzyScore(kws[k], q);
            if (ks > 0 && ks - 50 > s) s = ks - 50;
        }
        if (s > 0) scored.push({ app: all[i], score: s });
    }
    scored.sort(function (a, b) { return b.score - a.score; });
    return scored.map(function (x) { return x.app; });
}
