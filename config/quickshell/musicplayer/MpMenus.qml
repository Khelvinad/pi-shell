import QtQuick

Item {
    required property var mp

    function openMenu(items, x, y) {
        var out = [];
        for (var i = 0; i < items.length; i++) {
            var it = items[i];
            if (!it) continue;
            if (it.sep && (out.length === 0 || out[out.length - 1].sep)) continue;
            out.push(it);
        }
        while (out.length && out[out.length - 1].sep) out.pop();
        mp.menuCol.implicitW = 0;
        mp.menuItems = out;
        mp.menuX = x; mp.menuY = y;
        mp.menuOpen = true;
    }
    function runMenu(it) {
        mp.menuOpen = false;
        if (it && it.fn && !it.disabled) it.fn();
        Qt.callLater(mp.refocus);
    }
    function songMenu(i, x, y) {
        var t = mp.curItems[i];
        if (!t) return;
        if (!mp.isSel(i)) mp.clickSel(i, 0);
        var ps = mp.targetsFor(i);
        var one = ps.length === 1;
        var m = [];
        m.push({ icon: "play_arrow", label: mp.tx("Reproducir", "Play"), key: "Enter", fn: function () { mp.playFromView(i); } });
        m.push({ icon: "queue_play_next", label: mp.tx("Reproducir a continuación", "Play next"), fn: function () { mp.playNext(ps); } });
        m.push({ icon: "add_to_queue", label: mp.tx("Añadir a la cola", "Add to queue"), fn: function () { mp.addToQueue(ps); } });
        m.push({ icon: "playlist_add", label: mp.tx("Añadir a una lista…", "Add to playlist…"), fn: function () { mp.addToDlg(ps); } });
        m.push({ icon: "favorite", label: ps.every(function (p) { return mp.likedSet[p]; }) ? mp.tx("Quitar de «Me gusta»", "Remove from Liked") : mp.tx("Me gusta", "Like"), fn: function () { mp.likePaths(ps); } });
        m.push({ sep: true });
        m.push({ icon: "edit", label: one ? mp.tx("Editar etiquetas…", "Edit tags…") : mp.tx("Editar etiquetas de ", "Edit tags of ") + mp.songsLabel(ps.length) + "…", key: "Ctrl+E", fn: function () { mp.openEditor(ps, "tags"); } });
        if (one) m.push({ icon: "lyrics", label: mp.tx("Editar letra…", "Edit lyrics…"), fn: function () { mp.openEditor(ps, "tags", "lyrics"); } });
        if (one) m.push({ icon: "graphic_eq", label: mp.tx("Sincronizar letra…", "Sync lyrics…"), key: "Ctrl+Y", fn: function () { mp.openLyricSync(ps[0]); } });
        if (!one) m.push({ icon: "library_music", label: mp.tx("Crear álbum con la selección…", "Create album from selection…"), fn: function () { mp.openEditor(ps, "album"); } });
        m.push({ sep: true });
        if (one && t.al && mp.view !== "album") m.push({ icon: "album", label: mp.tx("Ir al álbum", "Go to album"), fn: function () { mp.go("album", mp.albumKeyOf(t)); } });
        if (one && mp.view !== "artist") m.push({ icon: "artist", label: mp.tx("Ir al artista", "Go to artist"), fn: function () { mp.go("artist", mp.albumArtistOf(t).toLowerCase()); } });
        if (one) m.push({ icon: "folder_open", label: mp.tx("Mostrar en Archivos", "Show in Files"), fn: function () { mp.revealInFiles(t.p); } });
        m.push({ sep: true });
        if (mp.view === "playlist" && mp.ordered) m.push({ icon: "arrow_upward", label: mp.tx("Subir", "Move up"), disabled: !one || i === 0, fn: function () { mp.movePlaylistItem(mp.viewArg, i, i - 1); } });
        if (mp.view === "playlist" && mp.ordered) m.push({ icon: "arrow_downward", label: mp.tx("Bajar", "Move down"), disabled: !one || i >= mp.curItems.length - 1, fn: function () { mp.movePlaylistItem(mp.viewArg, i, i + 1); } });
        if (mp.view === "playlist" && mp.ordered) m.push({ icon: "playlist_remove", label: mp.tx("Quitar de la lista", "Remove from playlist"), key: "Supr", fn: function () { mp.removeFromPlaylist(mp.viewArg, mp.isSel(i) ? mp.selIndices() : [i]); } });
        if (mp.view === "queue") {
            m.push({ icon: "arrow_upward", label: mp.tx("Subir", "Move up"), disabled: !one || i === 0, fn: function () { mp.moveInQueue(i, i - 1); var s = {}; s[i - 1] = true; mp.selIdx = s; mp.selRev++; } });
            m.push({ icon: "arrow_downward", label: mp.tx("Bajar", "Move down"), disabled: !one || i >= mp.curItems.length - 1, fn: function () { mp.moveInQueue(i, i + 1); var s = {}; s[i + 1] = true; mp.selIdx = s; mp.selRev++; } });
            m.push({ icon: "remove_circle", label: mp.tx("Quitar de la cola", "Remove from queue"), key: "Supr", fn: function () { mp.removeFromQueue(mp.isSel(i) ? mp.selIndices() : [i]); } });
        }
        m.push({ sep: true });
        if (!t.loose) m.push({ icon: "hide_source", label: mp.tx("Quitar de la biblioteca", "Remove from library"), fn: function () { mp.removeFromLibrary(ps, false); } });
        m.push({ icon: "delete", label: mp.tx("Mover a la papelera", "Move to trash"), danger: true, fn: function () { mp.removeFromLibrary(ps, true); } });
        mp.openMenu(m, x, y);
    }
    function trackMenu(t, x, y) {
        if (!t) return;
        var ps = [t.p];
        var m = [];
        m.push({ icon: "play_arrow", label: mp.tx("Reproducir", "Play"), fn: function () { mp.playPaths(ps, 0, ""); } });
        m.push({ icon: "queue_play_next", label: mp.tx("Reproducir a continuación", "Play next"), fn: function () { mp.playNext(ps); } });
        m.push({ icon: "add_to_queue", label: mp.tx("Añadir a la cola", "Add to queue"), fn: function () { mp.addToQueue(ps); } });
        m.push({ icon: "playlist_add", label: mp.tx("Añadir a una lista…", "Add to playlist…"), fn: function () { mp.addToDlg(ps); } });
        m.push({ icon: "favorite", label: mp.isLiked(t.p) ? mp.tx("Quitar de «Me gusta»", "Remove from Liked") : mp.tx("Me gusta", "Like"), fn: function () { mp.likePaths(ps); } });
        m.push({ sep: true });
        m.push({ icon: "edit", label: mp.tx("Editar etiquetas…", "Edit tags…"), fn: function () { mp.openEditor(ps, "tags"); } });
        m.push({ icon: "lyrics", label: mp.tx("Editar letra…", "Edit lyrics…"), fn: function () { mp.openEditor(ps, "tags", "lyrics"); } });
        m.push({ icon: "graphic_eq", label: mp.tx("Sincronizar letra…", "Sync lyrics…"), fn: function () { mp.openLyricSync(ps[0]); } });
        m.push({ sep: true });
        if (t.al && !t.loose) m.push({ icon: "album", label: mp.tx("Ir al álbum", "Go to album"), fn: function () { mp.go("album", mp.albumKeyOf(t)); } });
        if (!t.loose) m.push({ icon: "artist", label: mp.tx("Ir al artista", "Go to artist"), fn: function () { mp.go("artist", mp.albumArtistOf(t).toLowerCase()); } });
        m.push({ icon: "folder_open", label: mp.tx("Mostrar en Archivos", "Show in Files"), fn: function () { mp.revealInFiles(t.p); } });
        mp.openMenu(m, x, y);
    }
    function listMenu(name, paths, x, y) {
        mp.openMenu([
            { icon: "play_arrow", label: mp.tx("Reproducir", "Play"), disabled: !paths.length, fn: function () { mp.playPaths(paths, 0, name); } },
            { icon: "shuffle", label: mp.tx("Aleatorio", "Shuffle"), disabled: !paths.length, fn: function () { mp.shufflePaths(paths, name); } },
            { icon: "queue_play_next", label: mp.tx("Reproducir a continuación", "Play next"), disabled: !paths.length, fn: function () { mp.playNext(paths); } },
            { icon: "add_to_queue", label: mp.tx("Añadir a la cola", "Add to queue"), disabled: !paths.length, fn: function () { mp.addToQueue(paths); } },
            { sep: true },
            { icon: "playlist_add", label: mp.tx("Añadir a una lista…", "Add to playlist…"), disabled: !paths.length, fn: function () { mp.addToDlg(paths); } },
            { icon: "library_add", label: mp.tx("Guardar como lista nueva…", "Save as new playlist…"), disabled: !paths.length, fn: function () { mp.newPlaylistDlg(paths); } }
        ], x, y);
    }
    function albumMenu(a, x, y) {
        var ps = a.tracks.map(function (t) { return t.p; });
        mp.openMenu([
            { icon: "play_arrow", label: mp.tx("Reproducir", "Play"), fn: function () { mp.playPaths(ps, 0, a.name); } },
            { icon: "shuffle", label: mp.tx("Aleatorio", "Shuffle"), fn: function () { mp.shufflePaths(ps, a.name); } },
            { icon: "queue_play_next", label: mp.tx("Reproducir a continuación", "Play next"), fn: function () { mp.playNext(ps); } },
            { icon: "add_to_queue", label: mp.tx("Añadir a la cola", "Add to queue"), fn: function () { mp.addToQueue(ps); } },
            { icon: "playlist_add", label: mp.tx("Añadir a una lista…", "Add to playlist…"), fn: function () { mp.addToDlg(ps); } },
            { sep: true },
            { icon: "edit", label: mp.tx("Editar álbum…", "Edit album…"), fn: function () { mp.openEditor(ps, "album"); } },
            { icon: "artist", label: mp.tx("Ir al artista", "Go to artist"), fn: function () { mp.go("artist", a.artist.toLowerCase()); } },
            { icon: "folder_open", label: mp.tx("Mostrar en Archivos", "Show in Files"), fn: function () { mp.revealInFiles(ps[0]); } }
        ], x, y);
    }
    function artistMenu(a, x, y) {
        var ps = mp.sortTracks(a.tracks, "album", true).map(function (t) { return t.p; });
        mp.openMenu([
            { icon: "play_arrow", label: mp.tx("Reproducir", "Play"), fn: function () { mp.playPaths(ps, 0, a.name); } },
            { icon: "shuffle", label: mp.tx("Aleatorio", "Shuffle"), fn: function () { mp.shufflePaths(ps, a.name); } },
            { icon: "add_to_queue", label: mp.tx("Añadir a la cola", "Add to queue"), fn: function () { mp.addToQueue(ps); } },
            { icon: "playlist_add", label: mp.tx("Añadir a una lista…", "Add to playlist…"), fn: function () { mp.addToDlg(ps); } }
        ], x, y);
    }
    function playlistMenu(pl, x, y) {
        mp.openMenu([
            { icon: "play_arrow", label: mp.tx("Reproducir", "Play"), disabled: !pl.tracks.length, fn: function () { mp.playPaths(pl.tracks, 0, pl.name); } },
            { icon: "shuffle", label: mp.tx("Aleatorio", "Shuffle"), disabled: !pl.tracks.length, fn: function () { mp.shufflePaths(pl.tracks, pl.name); } },
            { icon: "add_to_queue", label: mp.tx("Añadir a la cola", "Add to queue"), disabled: !pl.tracks.length, fn: function () { mp.addToQueue(pl.tracks); } },
            { sep: true },
            { icon: "edit", label: mp.tx("Renombrar…", "Rename…"), disabled: !!pl.fav, fn: function () { mp.renamePlaylistDlg(pl.id); } },
            { icon: "notes", label: mp.tx("Descripción…", "Description…"), fn: function () { mp.descPlaylistDlg(pl.id); } },
            { icon: "add_photo_alternate", label: mp.tx("Cambiar portada…", "Change cover…"), fn: function () { mp.coverPlaylist(pl.id); } },
            pl.cover ? { icon: "hide_image", label: mp.tx("Quitar portada", "Remove cover"), fn: function () { mp.editPlaylist(pl.id, function (x) { x.cover = ""; }); } } : null,
            { icon: "ios_share", label: mp.tx("Exportar como M3U", "Export as M3U"), disabled: !pl.tracks.length, fn: function () { mp.exportPlaylist(pl.id); } },
            { sep: true },
            { icon: "delete", label: mp.tx("Eliminar lista", "Delete playlist"), danger: true, disabled: !!pl.fav, fn: function () { mp.deletePlaylist(pl.id); } }
        ], x, y);
    }
}
