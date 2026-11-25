import QtQuick

Item {
    required property var mp

    function init() {
        mp.call("init", {}, function (ok, d) {
            if (!ok) { mp.toast(d, true); return; }
            mp.home = d.home; mp.musicDir = d.musicDir; mp.hasMutagen = d.mutagen; mp.picker = d.picker; mp.hasMpris = d.mpris;
            var p = d.prefs || {};
            mp.volume = p.volume !== undefined ? p.volume : 0.8;
            mp.muted = !!p.muted;
            mp.shuffle = !!p.shuffle;
            mp.repeatMode = p.repeat || "off";
            mp.sortKey = p.sortKey || "title";
            mp.sortAsc = p.sortAsc !== false;
            mp.importMode = p.importMode || "copy";
            mp.dlFormat = p.dlFormat || "mp3";
            mp.dlSynced = p.dlSynced !== false;
            mp.onlineCheck();
            mp.panelTab = ["queue", "lyrics", "related", "info"].indexOf(p.panelTab) >= 0 ? p.panelTab : "queue";
            mp.recent = p.recent || [];
            mp.libDirs = p.libDirs || [];
            mp.extraFiles = p.extraFiles || [];
            if (p.view) { mp.view = p.view; }
            mp.playlists = d.playlists || [];
            mp.ensureLiked();
            mp.plRev++;
            mp.prefsLoaded = true;
            mp.inited = true;
            if (!mp.hasMutagen) mp.toast(mp.tx("Falta python-mutagen: no se podrán leer ni editar etiquetas", "python-mutagen is missing: tags can't be read or edited"), true);
            mp.rescan(false, d.state || {});
        });
    }
    function rescan(force, restore) {
        if (mp.scanning) return;
        mp.scanning = true; mp.scanDone = 0; mp.scanTotal = 0;
        mp.call("scan", { force: !!force }, function (ok, d) {
            mp.scanning = false;
            if (!ok) { mp.toast(d, true); return; }
            mp.setLibrary(d);
            if (restore) mp.restoreState(restore);
            mp.takeExternal();
            if (force) mp.toast(mp.tx("Biblioteca actualizada: ", "Library updated: ") + mp.songsLabel(d.length));
        }, function (ev) { mp.scanDone = ev.done; mp.scanTotal = ev.total; });
    }
    function setLibrary(list) {
        var m = {};
        // keep loose tracks that are in use by the queue
        for (var k in mp.tmap) if (mp.tmap[k] && mp.tmap[k].loose) m[k] = mp.tmap[k];
        for (var i = 0; i < list.length; i++) m[list[i].p] = list[i];
        mp.tracks = list;
        mp.tmap = m;
        mp.libRev++;
    }
    function upsertTracks(list) {
        if (!list || !list.length) return;
        var m = mp.tmap, arr = mp.tracks.slice(), idx = {};
        for (var i = 0; i < arr.length; i++) idx[arr[i].p] = i;
        for (var j = 0; j < list.length; j++) {
            var t = list[j];
            if (idx[t.p] !== undefined) arr[idx[t.p]] = t;
            else if (!(m[t.p] && m[t.p].loose)) { arr.push(t); idx[t.p] = arr.length - 1; }
            else { t = Object.assign({}, t, { loose: true }); }
            m[t.p] = t;
        }
        mp.tracks = arr;
        mp.tmap = m;
        mp.libRev++;
        if (mp.curPath && m[mp.curPath]) mp.loadCurInfo();
    }
    function dropTracks(paths) {
        var s = {};
        paths.forEach(function (p) { s[p] = true; });
        mp.tracks = mp.tracks.filter(function (t) { return !s[t.p]; });
        var m = mp.tmap;
        paths.forEach(function (p) { delete m[p]; });
        mp.tmap = m;
        mp.libRev++;
    }
    function onlineSearch(q) {
        q = (q || "").trim();
        if (!q) return;
        var seq = ++mp.onlineSeq;
        mp.onlineQ = q; mp.onlineBusy = true; mp.onlineErr = ""; mp.onlineSearched = true;
        mp.onlineRes = [];
        mp.call("online_search", { query: q, limit: 20 }, function (ok, d) {
            if (seq !== mp.onlineSeq) return;
            mp.onlineBusy = false;
            if (!ok) { mp.onlineErr = String(d); mp.onlineRes = []; return; }
            mp.onlineRes = d;
        });
    }
    function dlSet(id, o) {
        var m = Object.assign({}, mp.dl);
        m[id] = Object.assign({}, m[id] || {}, o);
        mp.dl = m;
    }
    function onlineDownload(it) {
        var cur = mp.dl[it.id];
        if (cur && cur.state === "run") return;
        mp.dlSet(it.id, { state: "run", line: mp.tx("Iniciando…", "Starting…"), err: "", path: "" });
        var rid = mp.call("online_download", { url: it.url, fmt: mp.dlFormat, synced: mp.dlSynced }, function (ok, d) {
            if (!ok) {
                if (String(d) === "cancelled") { mp.dlSet(it.id, { state: "", err: "" }); return; }
                mp.dlSet(it.id, { state: "err", err: String(d) });
                mp.toast(mp.tx("No se pudo descargar: ", "Download failed: ") + it.title + " — " + String(d), true);
                return;
            }
            mp.dlSet(it.id, { state: "done", path: d.paths && d.paths.length ? d.paths[0] : "" });
            if (d.tracks && d.tracks.length) mp.rescan(false);
            mp.toast(d.exists ? mp.tx("Ya estaba en tu biblioteca: ", "Already in your library: ") + it.title
                           : mp.tx("Descargada: ", "Downloaded: ") + it.title);
        }, function (ev) { mp.dlSet(it.id, { line: ev.line }); });
        mp.dlSet(it.id, { rid: rid });
    }
    function removeFromLibrary(paths, toTrash) {
        if (!paths.length) return;
        var n = paths.length;
        var title = toTrash ? mp.tx("Mover a la papelera", "Move to trash") : mp.tx("Quitar de la biblioteca", "Remove from library");
        var txt = toTrash
            ? (n === 1 ? mp.tx("El archivo «", "The file “") + mp.baseName(paths[0]) + mp.tx("» se moverá a la papelera.", "” will be moved to the trash.")
                       : mp.songsLabel(n) + mp.tx(" se moverán a la papelera.", " will be moved to the trash."))
            : (n === 1 ? mp.tx("«", "“") + (mp.trackOf(paths[0]) ? mp.trackOf(paths[0]).t : mp.baseName(paths[0])) + mp.tx("» dejará de aparecer en la biblioteca. El archivo no se borra.", "” will no longer show in the library. The file is kept.")
                       : mp.songsLabel(n) + mp.tx(" dejarán de aparecer en la biblioteca. Los archivos no se borran.", " will no longer show in the library. Files are kept."));
        mp.askConfirm(title, txt, toTrash ? mp.tx("Mover a la papelera", "Move to trash") : mp.tx("Quitar", "Remove"), true, function () {
            mp.call("remove", { paths: paths, trash: !!toTrash }, function (ok, done) {
                if (!ok) { mp.toast(done, true); return; }
                mp.dropTracks(done);
                var s = {};
                done.forEach(function (p) { s[p] = true; });
                var idx = [];
                mp.queue.forEach(function (p, i) { if (s[p]) idx.push(i); });
                if (idx.length) mp.removeFromQueue(idx);
                var plCh = false;
                mp.playlists.forEach(function (pl) { var l = pl.tracks.length; pl.tracks = pl.tracks.filter(function (p) { return !s[p]; }); if (pl.tracks.length !== l) plCh = true; });
                if (plCh) mp.savePlaylists();
                mp.clearSel();
                mp.toast(toTrash ? mp.tx("Movido a la papelera", "Moved to trash") : mp.tx("Quitado de la biblioteca", "Removed from library"));
            });
        });
    }
    function revealInFiles(p) {
        if (mp.gs && typeof mp.gs.openFileExplorer === "function") mp.gs.openFileExplorer(mp.dirName(p));
        else mp.call("open_external", { path: mp.dirName(p) });
    }
    function addLibDir() {
        mp.call("pick", { title: mp.tx("Carpeta de música", "Music folder"), kind: "dir" }, function (ok, d) {
            if (!ok || d.status !== "ok") { if (ok && d.status === "nopicker") mp.toast(mp.noPickerMsg(), true); return; }
            var dirs = mp.libDirs.slice();
            if (dirs.indexOf(d.paths[0]) < 0) dirs.push(d.paths[0]);
            mp.setLibDirs(dirs);
        });
    }
    function setLibDirs(dirs) {
        mp.call("lib_dirs", { dirs: dirs }, function (ok, d) {
            if (!ok) { mp.toast(d, true); return; }
            mp.libDirs = d;
            mp.rescan(false);
        });
    }
}
