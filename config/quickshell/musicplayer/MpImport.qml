import QtQuick

Item {
    required property var mp

    function impShow() {
        if (!mp.impBusy) { mp.impState = ""; mp.impMsg = ""; }
        mp.impCloseTimer.stop();
        mp.impOpen = true;
    }
    function impPick(kind) {
        if (mp.impBusy) return;
        mp.impCloseTimer.stop();
        mp.impMsg = "";
        mp.impState = "picking";
        mp.call("pick", { title: kind === "dir" ? mp.tx("Añadir carpeta de música", "Add music folder") : mp.tx("Añadir música", "Add music"), kind: kind || "audio" }, function (ok, d) {
            if (!ok) { mp.impFinish("err", d); return; }
            if (d.status === "nopicker") { mp.impFinish("err", mp.noPickerMsg()); return; }
            if (d.status !== "ok") { mp.impState = ""; return; }
            mp.impRun(d.paths, 0);
        });
    }
    function impHandleDrop(drop) {
        mp.impHover = false;
        mp.impOpen = true;
        var local = [], extra = 0;
        if (drop.hasUrls) {
            for (var i = 0; i < drop.urls.length; i++) {
                var p = mp.urlToPath(drop.urls[i]);
                if (p) local.push(p); else extra++;
            }
        }
        drop.accept(Qt.CopyAction);
        var pls = local.filter(mp.isPlaylistFile);
        local = local.filter(function (p) { return !mp.isPlaylistFile(p); });
        pls.forEach(function (p) { mp.importM3u(p, false); });
        if (!local.length) {
            if (pls.length) { mp.impOpen = false; return; }
            mp.impFinish("err", mp.tx("No se soltó ningún archivo local", "No local files were dropped"));
            return;
        }
        mp.impRun(local, extra);
    }
    function impRun(paths, extraBad) {
        mp.impState = "copying";
        mp.impDone = 0; mp.impTotal = 0; mp.impCur = "";
        mp.call("import", { paths: paths, mode: mp.importMode }, function (ok, d) {
            if (!ok) { mp.impFinish("err", d); return; }
            mp.upsertTracks(d.tracks);
            var bad = d.bad + (extraBad || 0);
            var parts = [];
            if (d.add) parts.push(mp.importMode === "copy" ? mp.nSongs(d.add, mp.tx("importada", "imported"), mp.tx("importadas", "imported"))
                                                         : mp.nSongs(d.add, mp.tx("añadida", "added"), mp.tx("añadidas", "added")));
            if (d.dup) parts.push(d.dup + mp.tx(" ya estaban en la biblioteca", " already in the library"));
            if (bad) parts.push(bad + mp.tx(" no válidas o ilegibles", " invalid or unreadable"));
            var kind = d.add && !bad ? "ok" : (d.add || d.dup ? "warn" : "err");
            mp.impFinish(kind, parts.length ? parts.join(" · ") : mp.tx("No se encontró audio compatible", "No compatible audio found"));
            if (d.add && mp.view !== "songs") mp.go("songs");
            if (d.add) { mp.sortKey = "added"; mp.sortAsc = true; }
        }, function (ev) { mp.impDone = ev.done; mp.impTotal = ev.total; mp.impCur = ev.cur || ""; });
    }
    function impFinish(kind, msg) {
        mp.impKind = kind; mp.impMsg = msg; mp.impState = "done";
        mp.impCloseTimer.restart();
    }
    function askInput(title, text, value, ok, cb, multi) {
        mp.dlgTitle = title; mp.dlgText = text || ""; mp.dlgValue = value || ""; mp.dlgOk = ok; mp.dlgDanger = false; mp.dlgMulti = !!multi; mp.dlgCb = cb;
        mp.dlgKind = "input";
    }
    function askConfirm(title, text, ok, danger, cb) {
        mp.dlgTitle = title; mp.dlgText = text || ""; mp.dlgOk = ok; mp.dlgDanger = !!danger; mp.dlgCb = cb;
        mp.dlgKind = "confirm";
    }
    function acceptDlg(v) {
        var cb = mp.dlgCb, k = mp.dlgKind;
        if (k === "input") { v = (v || "").trim(); if (!v && !mp.dlgMulti) return; }
        mp.dlgKind = ""; mp.dlgCb = null;
        if (cb) cb(v);
        Qt.callLater(mp.refocus);
    }
}
