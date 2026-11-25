import QtQuick

Item {
    required property var mp

    function go(v, arg) {
        mp.playerOpen = false;
        if (v === mp.view && arg === mp.viewArg) return;
        mp.navStack = mp.navStack.concat([{ v: mp.view, a: mp.viewArg, s: mp.search }]).slice(-30);
        if (["home", "explore", "songs", "albums", "artists", "playlists", "settings"].indexOf(v) >= 0) mp.navStack = [];
        mp.search = "";
        mp.view = v;
        mp.viewArg = arg === undefined ? null : arg;
        Qt.callLater(mp.refocus);
    }
    function openSearch() {
        if (mp.view === "search") return;
        mp.playerOpen = false;
        mp.navStack = mp.navStack.concat([{ v: mp.view, a: mp.viewArg, s: "" }]).slice(-30);
        mp.view = "search";
        mp.viewArg = null;
    }
    function back() {
        mp.playerOpen = false;
        if (!mp.navStack.length) {
            if (mp.view === "album") mp.go("albums");
            else if (mp.view === "artist") mp.go("artists");
            else if (mp.view === "playlist") mp.go("playlists");
            else if (mp.view === "collection") mp.go("explore");
            else if (mp.view !== "home") mp.go("home");
            return;
        }
        var s = mp.navStack[mp.navStack.length - 1];
        mp.navStack = mp.navStack.slice(0, -1);
        mp.view = s.v;
        mp.viewArg = s.a;
        mp.search = s.s || "";
    }
    function matches(t, q) {
        if (!q) return true;
        var hay = ((t.t || "") + " " + (t.ar || "") + " " + (t.al || "") + " " + (t.aa || "") + " " + (t.g || "")).toLowerCase();
        var parts = q.split(/\s+/);
        for (var i = 0; i < parts.length; i++) if (parts[i] && hay.indexOf(parts[i]) < 0) return false;
        return true;
    }
    function filterTracks(list, q) {
        q = (q || "").trim().toLowerCase();
        if (!q) return list;
        return list.filter(function (t) { return mp.matches(t, q); });
    }
    function sortTracks(list, key, asc) {
        var d = asc ? 1 : -1;
        var f;
        if (key === "artist") f = function (a, b) { return d * (mp.cmpStr(mp.artistOf(a), mp.artistOf(b)) || mp.cmpStr(a.al, b.al)) || mp.albumOrder(a, b); };
        else if (key === "album") f = function (a, b) { return d * mp.cmpStr(a.al, b.al) || mp.albumOrder(a, b); };
        else if (key === "dur") f = function (a, b) { return d * ((a.dur || 0) - (b.dur || 0)) || mp.cmpStr(a.t, b.t); };
        else if (key === "added") f = function (a, b) { return d * ((b.add || 0) - (a.add || 0)) || mp.cmpStr(a.t, b.t); };
        else if (key === "year") f = function (a, b) { return d * (mp.cmpStr(b.y, a.y)) || mp.cmpStr(a.al, b.al) || mp.albumOrder(a, b); };
        else f = function (a, b) { return d * mp.cmpStr(a.t, b.t) || mp.cmpStr(mp.artistOf(a), mp.artistOf(b)); };
        return list.slice().sort(f);
    }
    function clickSel(i, mods) {
        var m = mp.selIdx;
        if (mods & Qt.ShiftModifier && mp.selAnchor >= 0) {
            if (!(mods & Qt.ControlModifier)) m = {};
            var a = Math.min(mp.selAnchor, i), b = Math.max(mp.selAnchor, i);
            for (var k = a; k <= b; k++) m[k] = true;
        } else if (mods & Qt.ControlModifier) {
            if (m[i]) delete m[i]; else m[i] = true;
            mp.selAnchor = i;
        } else {
            m = {}; m[i] = true; mp.selAnchor = i;
        }
        mp.selIdx = m;
        mp.selRev++;
    }
    function targetsFor(i) {
        if (mp.isSel(i) && mp.selCount > 1) return mp.selPaths();
        return mp.curItems[i] ? [mp.curItems[i].p] : [];
    }
    function pushRecent(p) {
        if (!p || !mp.tmap[p] || mp.tmap[p].loose) return;
        var r = mp.recent.filter(function (x) { return x !== p; });
        r.unshift(p);
        mp.recent = r.slice(0, 60);
        mp.savePrefs();
    }
    function artsOf(list) {
        var out = [], seen = {};
        for (var i = 0; i < list.length && out.length < 4; i++) {
            var a = list[i].art;
            if (a && !seen[a]) { seen[a] = true; out.push(a); }
        }
        return out;
    }
    function greeting() {
        var h = new Date().getHours();
        return h < 6 ? mp.tx("Buenas noches", "Good night") : h < 12 ? mp.tx("Buenos días", "Good morning") : h < 20 ? mp.tx("Buenas tardes", "Good afternoon") : mp.tx("Buenas noches", "Good evening");
    }
    function viewLabel() {
        return mp.view === "album" && mp.curAlbum ? mp.curAlbum.name : mp.view === "artist" && mp.curArtist ? mp.curArtist.name
             : mp.view === "playlist" && mp.curPlaylist ? mp.curPlaylist.name : mp.view === "collection" ? mp.collection.name
             : mp.view === "search" ? mp.tx("Búsqueda: ", "Search: ") + mp.search : "";
    }
    function playFromView(i) {
        var it = mp.curItems;
        if (mp.view === "queue") { mp.loadIndex(i, true, 0); return; }
        var label = mp.viewLabel();
        mp.playPaths(it.map(function (t) { return t.p; }), i, label);
    }
    function playView(shuf) {
        var ps = mp.curItems.map(function (t) { return t.p; });
        var label = mp.viewLabel();
        if (shuf) mp.shufflePaths(ps, label); else mp.playPaths(ps, 0, label);
    }
    function deleteKey() {
        if (!mp.selCount) return;
        if (mp.view === "playlist" && mp.ordered) mp.removeFromPlaylist(mp.viewArg, mp.selIndices());
        else if (mp.view === "queue") mp.removeFromQueue(mp.selIndices());
        else mp.removeFromLibrary(mp.selPaths(), false);
    }
}
