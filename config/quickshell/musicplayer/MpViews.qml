import QtQuick

Item {
    required property var mp

    readonly property var albumData: {
        var _r = mp.libRev;
        var map = {}, list = [];
        for (var i = 0; i < mp.tracks.length; i++) {
            var t = mp.tracks[i];
            if (!t.al) continue;
            var k = mp.albumKeyOf(t);
            var a = map[k];
            if (!a) { a = map[k] = { key: k, name: t.al, artist: mp.albumArtistOf(t), year: "", art: "", genre: "", tracks: [], dur: 0 }; list.push(a); }
            a.tracks.push(t);
            a.dur += t.dur || 0;
            if (!a.art && t.art) a.art = t.art;
            if (!a.year && t.y) a.year = t.y;
            if (!a.genre && t.g) a.genre = t.g;
        }
        for (var j = 0; j < list.length; j++) list[j].tracks.sort(mp.albumOrder);
        list.sort(function (x, y) { return mp.cmpStr(x.name, y.name) || mp.cmpStr(x.artist, y.artist); });
        return { map: map, list: list };
    }
    readonly property var artistData: {
        var _r = mp.libRev;
        var map = {}, list = [];
        for (var i = 0; i < mp.tracks.length; i++) {
            var t = mp.tracks[i];
            var n = mp.albumArtistOf(t);
            var k = n.toLowerCase();
            var a = map[k];
            if (!a) { a = map[k] = { key: k, name: n, art: "", tracks: [], albums: [], _al: {} }; list.push(a); }
            a.tracks.push(t);
            if (!a.art && t.art) a.art = t.art;
            if (t.al) { var ak = mp.albumKeyOf(t); if (!a._al[ak]) { a._al[ak] = true; a.albums.push(ak); } }
        }
        list.sort(function (x, y) { return mp.cmpStr(x.name, y.name); });
        return { map: map, list: list };
    }
    readonly property var albumsView: {
        var q = mp.search.trim().toLowerCase();
        if (!q) return albumData.list;
        return albumData.list.filter(function (a) { return (a.name + " " + a.artist + " " + a.genre).toLowerCase().indexOf(q) >= 0; });
    }
    readonly property var artistsView: {
        var q = mp.search.trim().toLowerCase();
        if (!q) return artistData.list;
        return artistData.list.filter(function (a) { return a.name.toLowerCase().indexOf(q) >= 0; });
    }
    readonly property var curArtistAlbums: {
        if (!mp.curArtist) return [];
        var m = albumData.map;
        return mp.curArtist.albums.map(function (k) { return m[k]; }).filter(Boolean)
            .sort(function (a, b) { return mp.cmpStr(b.year, a.year) || mp.cmpStr(a.name, b.name); });
    }
    readonly property var curItems: {
        var _r = mp.libRev, _p = mp.plRev, _q = mp.queueRev;
        if (mp.view === "songs") return mp.songsView;
        if (mp.view === "album") return mp.curAlbum ? mp.filterTracks(mp.curAlbum.tracks, mp.search) : [];
        if (mp.view === "artist") return mp.curArtist ? mp.filterTracks(mp.sortTracks(mp.curArtist.tracks, "album", true), mp.search) : [];
        if (mp.view === "playlist") return mp.curPlaylist ? mp.filterTracks(mp.tracksOf(mp.curPlaylist.tracks), mp.search) : [];
        if (mp.view === "queue") return mp.tracksOf(mp.queue);
        if (mp.view === "search") return searchSongs;
        if (mp.view === "collection") return collection.tracks;
        return [];
    }
    readonly property var searchSongs: {
        var _r = mp.libRev;
        var q = mp.search.trim().toLowerCase();
        if (!q) return [];
        var list = mp.filterTracks(mp.tracks, q);
        var rank = function (t) { var x = (t.t || "").toLowerCase(), i = x.indexOf(q); return i === 0 ? 0 : i > 0 ? 1 : 2; };
        return list.slice().sort(function (a, b) { return rank(a) - rank(b) || mp.cmpStr(a.t, b.t); });
    }
    readonly property var playlistsView: {
        var _p = mp.plRev;
        var q = mp.search.trim().toLowerCase();
        return q ? mp.playlists.filter(function (p) { return p.name.toLowerCase().indexOf(q) >= 0; }) : mp.playlists.slice();
    }
    readonly property var genreData: {
        var _r = mp.libRev, map = {}, list = [];
        for (var i = 0; i < mp.tracks.length; i++) {
            var t = mp.tracks[i], g = (t.g || "").trim();
            if (!g) continue;
            var k = g.toLowerCase(), o = map[k];
            if (!o) { o = map[k] = { key: k, name: g, tracks: [] }; list.push(o); }
            o.tracks.push(t);
        }
        list.sort(function (a, b) { return b.tracks.length - a.tracks.length || mp.cmpStr(a.name, b.name); });
        return { map: map, list: list };
    }
    readonly property var decadeData: {
        var _r = mp.libRev, map = {}, list = [];
        for (var i = 0; i < mp.tracks.length; i++) {
            var t = mp.tracks[i];
            var m = /(\d{4})/.exec(t.y || "");
            if (!m) continue;
            var d = Math.floor(parseInt(m[1], 10) / 10) * 10;
            if (d < 1900 || d > 2090) continue;
            var o = map[d];
            if (!o) { o = map[d] = { key: String(d), name: mp.decadeName(d), tracks: [] }; list.push(o); }
            o.tracks.push(t);
        }
        list.sort(function (a, b) { return parseInt(b.key) - parseInt(a.key); });
        return { map: map, list: list };
    }
    readonly property var mixes: {
        var _r = mp.libRev, out = [];
        var mk = function (name, list) { var l = mp.shuffled(list).slice(0, 60); return { name: name, sub: mp.songsLabel(l.length), tracks: l, arts: mp.artsOf(l) }; };
        if (mp.tracks.length >= 2) out.push(mk(tx("Mix aleatorio", "Shuffle mix"), mp.tracks));
        artistData.list.filter(function (a) { return a.tracks.length >= 3; })
            .sort(function (a, b) { return b.tracks.length - a.tracks.length; }).slice(0, 3)
            .forEach(function (a) { out.push(mk(tx("Mix de ", "Mix of ") + a.name, a.tracks)); });
        genreData.list.filter(function (g) { return g.tracks.length >= 3; }).slice(0, 3)
            .forEach(function (g) { out.push(mk("Mix " + g.name, g.tracks)); });
        return out;
    }
    readonly property var recentTracks: {
        var _r = mp.libRev, out = [];
        for (var i = 0; i < mp.recent.length && out.length < 20; i++) { var t = mp.tmap[mp.recent[i]]; if (t && !t.loose) out.push(t); }
        return out;
    }
    readonly property var newAlbums: {
        var _r = mp.libRev;
        var mx = function (a) { var m = 0; for (var i = 0; i < a.tracks.length; i++) m = Math.max(m, a.tracks[i].add || 0); return m; };
        return albumData.list.slice().sort(function (a, b) { return mx(b) - mx(a); }).slice(0, 20);
    }
    readonly property var collection: {
        var _r = mp.libRev, _p = mp.plRev;
        var none = { name: "", tracks: [] };
        if (mp.view !== "collection" || !mp.viewArg) return none;
        var a = String(mp.viewArg);
        if (a === "recent") return { name: tx("Novedades", "New additions"), tracks: mp.sortTracks(mp.tracks, "added", true) };
        if (a.indexOf("genre:") === 0) { var g = genreData.map[a.substring(6)]; return g ? { name: g.name, tracks: mp.sortTracks(g.tracks, "artist", true) } : none; }
        if (a.indexOf("decade:") === 0) { var d = decadeData.map[a.substring(7)]; return d ? { name: d.name, tracks: mp.sortTracks(d.tracks, "year", true) } : none; }
        if (a.indexOf("mix:") === 0) { var m = mixes[parseInt(a.substring(4))]; return m ? { name: m.name, tracks: m.tracks } : none; }
        return none;
    }
    readonly property var curArtistRest: {
        if (!mp.curArtistObj) return [];
        var k = mp.cur && mp.cur.al ? mp.albumKeyOf(mp.cur) : "";
        return mp.sortTracks(mp.curArtistObj.tracks, "album", true).filter(function (t) { return !k || mp.albumKeyOf(t) !== k; }).slice(0, 15);
    }
    readonly property var curArtistOtherAlbums: {
        if (!mp.curArtistObj) return [];
        var k = mp.cur && mp.cur.al ? mp.albumKeyOf(mp.cur) : "";
        return mp.curArtistObj.albums.filter(function (x) { return x !== k; }).map(function (x) { return albumData.map[x]; }).filter(Boolean);
    }
}
