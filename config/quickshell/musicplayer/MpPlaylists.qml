import QtQuick

Item {
    required property var mp

    function takeExternal() {
        if (!mp.gs || !mp.inited || typeof mp.gs.musicPlayerQueue === "undefined") return;
        if (mp.gs.musicPlayerReq === mp._extSeen) return;
        mp._extSeen = mp.gs.musicPlayerReq;
        var q = mp.gs.musicPlayerQueue || [];
        mp.gs.musicPlayerQueue = [];
        if (q.length) mp.openExternal(q);
    }
    function openExternal(paths) {
        var pls = paths.filter(mp.isPlaylistFile);
        pls.forEach(function (p) { mp.importM3u(p, true); });
        var rest = paths.filter(function (p) { return !mp.isPlaylistFile(p); });
        if (!rest.length) return;
        mp.call("expand", { paths: rest }, function (ok, list) { if (ok) mp._playLoose(list); else mp.toast(list, true); });
    }
    function _playLoose(auds) {
        if (!auds.length) { mp.toast(mp.tx("No hay audio compatible ahí", "No compatible audio there"), true); return; }
        var m = mp.tmap;
        auds.forEach(function (p) {
            if (!m[p]) m[p] = { p: p, t: mp.baseName(p).replace(/\.[^.]+$/, ""), ar: "", al: "", aa: "", n: 0, dn: 0, y: "", g: "", dur: 0, art: "", lyr: false, ext: mp.extOf(p), loose: true };
        });
        mp.tmap = m;
        mp.libRev++;
        mp.playPaths(auds, 0, "");
    }
    function ensureLiked() {
        if (mp.playlistById("liked")) return;
        mp.playlists = [{ id: "liked", fav: true, name: mp.tx("Me gusta", "Liked songs"), desc: "", cover: "", tracks: [], created: Math.floor(Date.now() / 1000) }].concat(mp.playlists);
        mp.savePlaylists();
    }
    function likePaths(paths) {
        paths = (paths || []).filter(Boolean);
        if (!paths.length) return;
        mp.ensureLiked();
        var pl = mp.playlistById("liked");
        if (!pl) return;
        var all = paths.every(function (p) { return mp.likedSet[p]; });
        if (all) pl.tracks = pl.tracks.filter(function (p) { return paths.indexOf(p) < 0; });
        else {
            var have = {};
            pl.tracks.forEach(function (p) { have[p] = true; });
            pl.tracks = paths.filter(function (p) { return !have[p]; }).concat(pl.tracks);
        }
        mp.savePlaylists();
        mp.toast(all ? mp.tx("Quitada de «Me gusta»", "Removed from Liked") : mp.tx("Añadida a «Me gusta»", "Added to Liked"));
    }
    function savePlaylists() {
        mp.playlists = mp.playlists.map(function (p) { return Object.assign({}, p, { tracks: p.tracks.slice() }); });
        mp.plRev++;
        mp.call("playlists_save", { playlists: mp.playlists });
    }
    function createPlaylist(name, paths, cb) {
        var pl = { id: mp.uid(), name: name, desc: "", cover: "", tracks: paths || [], created: Math.floor(Date.now() / 1000) };
        mp.playlists = mp.playlists.concat([pl]);
        mp.savePlaylists();
        if (cb) cb(pl);
        return pl;
    }
    function addToPlaylist(id, paths) {
        var pl = mp.playlistById(id);
        if (!pl) return;
        var have = {}, added = 0;
        pl.tracks.forEach(function (p) { have[p] = true; });
        paths.forEach(function (p) { if (!have[p]) { pl.tracks.push(p); have[p] = true; added++; } });
        mp.savePlaylists();
        mp.toast(added ? mp.nSongs(added, mp.tx("añadida", "added"), mp.tx("añadidas", "added")) + mp.tx(" a «", " to “") + pl.name + mp.tx("»", "”")
                    : mp.tx("Ya estaban en «", "Already in “") + pl.name + mp.tx("»", "”"));
    }
    function removeFromPlaylist(id, indices) {
        var pl = mp.playlistById(id);
        if (!pl) return;
        var s = {};
        indices.forEach(function (i) { s[i] = true; });
        pl.tracks = pl.tracks.filter(function (p, i) { return !s[i]; });
        mp.clearSel();
        mp.savePlaylists();
    }
    function movePlaylistItem(id, from, to) {
        var pl = mp.playlistById(id);
        if (!pl || from === to || to < 0 || to >= pl.tracks.length) return;
        var x = pl.tracks.splice(from, 1)[0];
        pl.tracks.splice(to, 0, x);
        mp.savePlaylists();
        var m = {}; m[to] = true; mp.selIdx = m; mp.selAnchor = to; mp.selRev++;
    }
    function deletePlaylist(id) {
        var pl = mp.playlistById(id);
        if (!pl || pl.fav) return;
        mp.askConfirm(mp.tx("Eliminar lista", "Delete playlist"),
                   mp.tx("¿Eliminar «", "Delete “") + pl.name + mp.tx("»? Las canciones no se borran.", "”? Songs are not deleted."),
                   mp.tx("Eliminar", "Delete"), true, function () {
            mp.playlists = mp.playlists.filter(function (x) { return x.id !== id; });
            mp.savePlaylists();
            if (mp.view === "playlist" && mp.viewArg === id) mp.go("playlists");
        });
    }
    function newPlaylistDlg(paths) {
        mp.askInput(mp.tx("Nueva lista", "New playlist"), mp.tx("Nombre de la lista", "Playlist name"), "", mp.tx("Crear", "Create"), function (n) {
            var pl = mp.createPlaylist(n, paths || []);
            if (paths && paths.length) mp.toast(mp.songsLabel(paths.length) + mp.tx(" en «", " in “") + n + mp.tx("»", "”"));
            else mp.go("playlist", pl.id);
        });
    }
    function renamePlaylistDlg(id) {
        var pl = mp.playlistById(id);
        if (!pl || pl.fav) return;
        mp.askInput(mp.tx("Renombrar lista", "Rename playlist"), "", pl.name, mp.tx("Guardar", "Save"), function (n) { mp.editPlaylist(id, function (x) { x.name = n; }); });
    }
    function descPlaylistDlg(id) {
        var pl = mp.playlistById(id);
        if (!pl) return;
        mp.askInput(mp.tx("Descripción", "Description"), "", pl.desc || "", mp.tx("Guardar", "Save"), function (n) { mp.editPlaylist(id, function (x) { x.desc = n; }); }, true);
    }
    function coverPlaylist(id) {
        var pl = mp.playlistById(id);
        if (!pl) return;
        mp.call("pick", { title: mp.tx("Portada de la lista", "Playlist cover"), kind: "image" }, function (ok, d) {
            if (!ok || d.status !== "ok") { if (ok && d.status === "nopicker") mp.toast(mp.noPickerMsg(), true); return; }
            mp.call("playlist_cover", { file: d.paths[0] }, function (ok2, c) {
                if (!ok2) { mp.toast(c, true); return; }
                mp.editPlaylist(id, function (x) { x.cover = c; });
            });
        });
    }
    function exportPlaylist(id) {
        var pl = mp.playlistById(id);
        if (!pl) return;
        var dest = (mp.libDirs[0] || mp.musicDir || mp.home) + "/" + pl.name.replace(/[\/\\:*?"<>|]/g, "_") + ".m3u";
        mp.call("export_m3u", { dest: dest, paths: pl.tracks }, function (ok, d) {
            if (ok) mp.toast(mp.tx("Exportada a ", "Exported to ") + mp.prettyPath(d)); else mp.toast(d, true);
        });
    }
    function importM3u(path, play) {
        mp.call("read_m3u", { path: path }, function (ok, list) {
            if (!ok) { mp.toast(list, true); return; }
            if (!list.length) { mp.toast(mp.tx("La lista no tiene canciones accesibles", "The playlist has no reachable songs"), true); return; }
            var missing = list.filter(function (p) { return !mp.tmap[p] || mp.tmap[p].loose; });
            var finish = function () {
                var pl = mp.createPlaylist(mp.baseName(path).replace(/\.m3u8?$/i, ""), list);
                mp.toast(mp.tx("Lista importada: ", "Playlist imported: ") + pl.name);
                if (play) mp.playPaths(list, 0, pl.name);
                else mp.go("playlist", pl.id);
            };
            if (!missing.length) { finish(); return; }
            mp.call("import", { paths: missing, mode: "add" }, function (ok2, d) {
                if (ok2) mp.upsertTracks(d.tracks);
                finish();
            });
        });
    }
    function plArts(pl) {
        var _r = mp.libRev;
        if (!pl) return [];
        if (pl.cover) return [pl.cover];
        var out = [], seen = {};
        for (var i = 0; i < pl.tracks.length && out.length < 4; i++) {
            var t = mp.tmap[pl.tracks[i]];
            if (t && t.art && !seen[t.art]) { seen[t.art] = true; out.push(t.art); }
        }
        return out;
    }
}
