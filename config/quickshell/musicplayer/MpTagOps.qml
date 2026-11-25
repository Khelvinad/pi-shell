import QtQuick

Item {
    required property var mp

    function openEditor(paths, mode, tab) {
        paths = (paths || []).filter(function (p) { return !!p; });
        if (!paths.length) return;
        if (!mp.hasMutagen) { mp.toast(mp.tx("Instala python-mutagen para editar etiquetas", "Install python-mutagen to edit tags"), true); return; }
        mp.menuOpen = false;
        mp.edPaths = paths;
        mp.edMode = mode || "tags";
        mp.edTab = tab === "lyrics" && paths.length === 1 ? "lyrics" : "info";
        mp.edInfo = null; mp.edVals = ({}); mp.edCoverMode = "keep"; mp.edCoverFile = ""; mp.edCoverShown = "";
        mp.edNumber = mp.edMode === "album";
        mp.edLyrics = ""; mp.edLyricsDirty = false; mp.edLrcSidecar = false; mp.edSaving = false;
        mp.edLoading = true;
        mp.edOpen = true;
        var infos = [], left = Math.min(paths.length, 200);
        var sample = paths.slice(0, 200);
        sample.forEach(function (p, k) {
            mp.call("track_get", { path: p }, function (ok, d) {
                infos[k] = ok ? d : null;
                if (--left > 0) return;
                mp.edFill(infos.filter(Boolean));
            });
        });
    }
    function edFill(infos) {
        mp.edLoading = false;
        if (!infos.length) { mp.toast(mp.tx("No se pudieron leer las etiquetas", "Couldn't read tags"), true); mp.edOpen = false; return; }
        mp.edInfo = infos[0];
        var v = {};
        mp.edFields.forEach(function (f) {
            var x = infos[0].tags[f] || "";
            for (var i = 1; i < infos.length; i++) if ((infos[i].tags[f] || "") !== x) { x = mp.mixedVal; break; }
            v[f] = x;
        });
        if (mp.edMode === "album") {
            if (v.album === mp.mixedVal || !v.album) v.album = v.album === mp.mixedVal ? "" : v.album;
            if (v.albumartist === mp.mixedVal || !v.albumartist) v.albumartist = v.artist !== mp.mixedVal ? v.artist : "";
            if (v.year === mp.mixedVal) v.year = "";
            if (v.genre === mp.mixedVal) v.genre = "";
        }
        mp.edVals = v;
        var arts = {}, nArt = 0;
        infos.forEach(function (d) { var a = d.embeddedArt ? d.art : ""; if (!arts[a]) { arts[a] = true; nArt++; } });
        mp.edCoverShown = nArt === 1 ? (infos[0].embeddedArt ? infos[0].art : "") : (infos[0].art || "");
        mp.edCoverMixed = nArt > 1;
        mp.edFolderArt = infos[0].folderArt || "";
        mp.edCoverOrig = mp.edCoverShown;
        mp.edCoverMixedOrig = mp.edCoverMixed;
        var L = infos[0].tags.lyrics || "";
        if (!L.trim() && infos[0].lrcText) { L = infos[0].lrcText; mp.edLrcSidecar = true; }
        else mp.edLrcSidecar = !!infos[0].lrc;
        mp.edLyrics = L;
        mp.edLyricsDirty = false;
        mp.edRev++;
    }
    function stampLine(area) {
        var t = area.text, pos = area.cursorPosition;
        var ls = t.lastIndexOf("\n", pos - 1) + 1;
        var le = t.indexOf("\n", pos);
        if (le < 0) le = t.length;
        var line = t.substring(ls, le).replace(/^\s*(\[\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?\])+\s*/, "");
        var s = Math.max(0, mp.posSec - 0.2), m = Math.floor(s / 60), sec = s - m * 60;
        var ss = sec.toFixed(2);
        if (ss.length < 5) ss = "0" + ss;
        var st = "[" + (m < 10 ? "0" : "") + m + ":" + ss + "]";
        area.text = t.substring(0, ls) + st + line + t.substring(le);
        var np = ls + st.length + line.length + 1;
        area.cursorPosition = Math.min(np, area.text.length);
        area.forceActiveFocus();
    }
    function edPickCover() {
        mp.call("pick", { title: mp.tx("Elegir carátula", "Choose cover"), kind: "image" }, function (ok, d) {
            if (!ok || d.status !== "ok") { if (ok && d.status === "nopicker") mp.toast(mp.noPickerMsg(), true); return; }
            mp.edSetCover(d.paths[0]);
        });
    }
    function edFetchLyrics() {
        if (!mp.edInfo) return;
        var tg = mp.edInfo.tags;
        var title = mp.edFieldValue("title") || tg.title || (mp.trackOf(mp.edPaths[0]) ? mp.trackOf(mp.edPaths[0]).t : "");
        var artist = mp.edFieldValue("artist") || tg.artist;
        if (!title) { mp.toast(mp.tx("Pon al menos el título para buscar la letra", "Set at least the title to search lyrics"), true); return; }
        mp.edFetching = true;
        mp.call("lyrics_fetch", { title: title, artist: artist, album: mp.edFieldValue("album") || tg.album, duration: mp.edInfo.duration }, function (ok, d) {
            mp.edFetching = false;
            if (!ok) { mp.toast(mp.tx("No se pudo buscar la letra: ", "Lyrics search failed: ") + d, true); return; }
            if (!d.found) { mp.toast(mp.tx("No se encontró letra para esta canción", "No lyrics found for this song"), true); return; }
            mp.edLyrics = d.synced || d.plain;
            mp.edLyricsDirty = true;
            mp.edRev++;
            mp.toast(d.synced ? mp.tx("Letra sincronizada encontrada", "Synced lyrics found") : mp.tx("Letra encontrada (sin sincronizar)", "Lyrics found (not synced)"));
        });
    }
    function edImportLrc() {
        mp.call("pick", { title: mp.tx("Importar letra", "Import lyrics"), kind: "lrc" }, function (ok, d) {
            if (!ok || d.status !== "ok") { if (ok && d.status === "nopicker") mp.toast(mp.noPickerMsg(), true); return; }
            mp.call("read_text", { path: d.paths[0] }, function (ok2, txt) {
                if (!ok2) { mp.toast(txt, true); return; }
                mp.edLyrics = txt; mp.edLyricsDirty = true; mp.edRev++;
            });
        });
    }
    function edSave() {
        if (mp.edSaving || !mp.edInfo) return;
        var changes = {};
        mp.edFields.forEach(function (f) {
            var it = mp.edFieldItems[f];
            if (!it || !it.visible) return;
            var nv = it.text.trim(), ov = mp.edVals[f];
            if (ov === mp.mixedVal) { if (it.touched) changes[f] = nv; }
            else if (nv !== (ov || "")) changes[f] = nv;
        });
        var per = {};
        if (mp.edMulti && mp.edNumber) {
            mp.edPaths.forEach(function (p, i) { per[p] = { track: String(i + 1), tracktotal: String(mp.edPaths.length) }; });
            delete changes.track; delete changes.tracktotal;
        }
        var lyricsDirty = mp.edLyricsDirty && !mp.edMulti;
        if (lyricsDirty) changes.lyrics = mp.edLyrics;
        var cover = { mode: mp.edCoverMode, file: mp.edCoverFile };
        if (!Object.keys(changes).length && !Object.keys(per).length && mp.edCoverMode === "keep" && !(lyricsDirty)) { mp.edOpen = false; return; }
        mp.edSaving = true;
        var paths = mp.edPaths.slice();
        var afterLrc = function () {
            mp.call("tags_write", { paths: paths, tags: changes, perTrack: per, cover: cover,
                                    lrcSidecar: lyricsDirty && !mp.edLrcSidecar ? "delete" : "" }, function (ok, d) {
                mp.edSaving = false;
                if (!ok) { mp.toast(d, true); return; }
                mp.upsertTracks(d.tracks);
                if (d.errors && d.errors.length) mp.toast(mp.tx("Algunos archivos no se pudieron guardar: ", "Some files couldn't be saved: ") + d.errors.slice(0, 2).join("; "), true);
                else mp.toast(paths.length === 1 ? mp.tx("Etiquetas guardadas", "Tags saved") : mp.nSongs(paths.length, "", mp.tx("actualizadas", "updated")));
                mp.edOpen = false;
                if (mp.edMode === "album" && changes.album) {
                    var t = mp.tmap[paths[0]];
                    if (t && t.al) mp.go("album", mp.albumKeyOf(t));
                }
                Qt.callLater(mp.refocus);
            }, function (ev) {});
        };
        if (lyricsDirty && mp.edLrcSidecar) mp.call("lrc_save", { path: paths[0], text: mp.edLyrics }, function () { afterLrc(); });
        else afterLrc();
    }
    function quickFetchLyrics() {
        var t = mp.cur, p = mp.curPath;
        if (!t || mp.npFetching) return;
        mp.npFetching = true;
        mp.call("lyrics_fetch", { title: t.t, artist: t.ar || t.aa, album: t.al, duration: mp.durSec }, function (ok, d) {
            if (!ok) { mp.npFetching = false; mp.toast(mp.tx("No se pudo buscar la letra: ", "Lyrics search failed: ") + d, true); return; }
            if (!d.found) { mp.npFetching = false; mp.toast(mp.tx("No se encontró letra para esta canción", "No lyrics found for this song"), true); return; }
            mp.call("tags_write", { paths: [p], tags: { lyrics: d.synced || d.plain } }, function (ok2, r) {
                mp.npFetching = false;
                if (!ok2) {
                    if (p === mp.curPath) mp.lyr = mp.parseLrc(d.synced || d.plain);
                    mp.toast(mp.tx("Letra encontrada, pero no se pudo guardar: ", "Lyrics found but couldn't be saved: ") + r, true);
                    return;
                }
                mp.upsertTracks(r.tracks);
                mp.toast(d.synced ? mp.tx("Letra sincronizada guardada en el archivo", "Synced lyrics saved to the file") : mp.tx("Letra guardada en el archivo", "Lyrics saved to the file"));
            });
        });
    }
    function openLyricSync(p, text) {
        if (!p) return;
        if (!mp.hasMutagen) { mp.toast(mp.tx("Instala python-mutagen para editar letras", "Install python-mutagen to edit lyrics"), true); return; }
        mp.menuOpen = false;
        if (mp.lyrFull) mp.setLyrFull(false);
        mp.edOpen = false;
        mp.lyrSync.openFor(p, text || "");
    }
}
