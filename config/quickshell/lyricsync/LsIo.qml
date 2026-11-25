import QtQuick

Item {
    required property var ls

    function openFor(p, initialText) {
        if (!p || !ls.mp) return;
        ls.path = p;
        ls.info = null; ls.peaks = []; ls.waveErr = ""; ls.segs = []; ls.blocks = []; ls.meta = []; ls.note = "";
        ls.sel = ({}); ls.selRev++; ls.focB = -1; ls.focI = -1; ls.focRev++; ls.selSeg = -1;
        ls.hist = []; ls.fut = []; ls.ver = 0; ls.verSeq = 0; ls.savedVer = 0;
        ls.tool = "select"; ls.playT = 0; ls.scrollX = 0; ls.confirmKind = ""; ls.saving = false;
        ls.loading = true;
        ls.wasMainPlaying = ls.mp.playing;
        if (ls.mp.playing) ls.mp.togglePlay();
        ls.open = true;
        ls.forceActiveFocus();
        ls.mp.call("track_get", { path: p }, function (ok, d) {
            if (p !== ls.path || !ls.open) return;
            ls.loading = false;
            if (!ok) { ls.mp.toast(ls.tx("No se pudo leer la canción: ", "Couldn't read the song: ") + d, true); ls.close(true); return; }
            ls.info = d;
            ls.dur = d.duration || 0;
            ls.segs = [{ s: 0, e: ls.dur, on: true }];
            ls.hasTag = !!(d.tags && (d.tags.lyrics || "").trim());
            ls.hasLrc = !!(d.lrcText || "").trim();
            ls.target = ls.hasTag && ls.hasLrc ? "both" : ls.hasLrc ? "lrc" : "tag";
            var useLrc = ls.hasLrc && (!ls.hasTag || (ls.mp.parseLrc(d.lrcText).synced && !ls.mp.parseLrc(d.tags.lyrics).synced));
            ls.src = useLrc ? "lrc" : "tag";
            var text = initialText ? initialText : (useLrc ? d.lrcText : (d.tags.lyrics || ""));
            ls.loadText(text, !!initialText);
            ls.player.source = ls.mp.fileUrl(p);
            ls.initialView();
            ls.loadWave();
        });
    }
    function loadWave() {
        var p = ls.path;
        ls.waveLoading = true; ls.waveErr = "";
        ls.runTool(["peaks", p, String(100)], function (ok, r) {
            if (p !== ls.path) return;
            ls.waveLoading = false;
            if (!ok) { ls.waveErr = String(r); return; }
            ls.peakRate = r.rate || 100;
            if (r.dur > 0 && Math.abs(r.dur - ls.dur) > 0.05) {
                ls.dur = r.dur;
                if (ls.segs.length === 1) ls.segs = [{ s: 0, e: ls.dur, on: true }];
                ls.fit();
            }
            ls.peaks = r.peaks || [];
        });
    }
    function requestClose() {
        if (ls.saving) return;
        if (ls.confirmKind !== "") { ls.confirmKind = ""; return; }
        if (ls.dirty) { ls.askConfirm("close", function () { ls.close(true); }); return; }
        ls.close(true);
    }
    function close(force) {
        if (!force && ls.dirty) return ls.requestClose();
        ls.player.stop();
        ls.player.source = "";
        ls.open = false;
        ls.confirmKind = "";
        if (ls.wasMainPlaying && ls.mp && !ls.mp.playing) ls.mp.togglePlay();
        ls.wasMainPlaying = false;
        if (ls.mp) Qt.callLater(ls.mp.refocus);
    }
    function loadText(text, markDirty) {
        var r = ls.parseEdit(text || "");
        ls.meta = r.meta;
        var bl;
        if (r.synced) { bl = ls.buildBlocks(r.items, r.multi); ls.note = ""; }
        else if (r.plain.some(function (x) { return x !== ""; })) { bl = ls.buildPlain(r.plain); ls.note = ls.tx("La letra no tenía tiempos: se repartió a lo largo de la canción. Arrastra los bloques o usa T para marcarlos.", "The lyrics had no timestamps: they were spread across the song. Drag the blocks or use T to stamp them."); }
        else { bl = []; ls.note = ""; }
        ls.blocks = ls.normBlocks(bl);
        ls.origFirst = ls.blocks.length ? ls.blocks[0].lines[0].t : -1;
        ls.sel = ({}); ls.selRev++;
        ls.focB = ls.blocks.length ? ls.blocks[0].id : -1; ls.focI = ls.blocks.length ? 0 : -1; ls.focRev++;
        if (markDirty || bl.length && !r.synced) ls.ver = ++ls.verSeq;
    }
    function runTool(args, cb) {
        var q = ls._toolQ.slice(); q.push({ args: args, cb: cb }); ls._toolQ = q;
        if (ls.toolProc.done) ls._toolNext();
    }
    function _toolNext() {
        if (!ls._toolQ.length || !ls.toolProc.done) return;
        var q = ls._toolQ.slice(), j = q.shift(); ls._toolQ = q;
        ls.toolProc.cb = j.cb; ls.toolProc.done = false;
        ls.toolProc.command = ["python3", ls.toolPath].concat(j.args);
        ls.toolProc.running = true;
    }
    function _toolDone(text) {
        if (ls.toolProc.done) return;
        ls.toolProc.done = true;
        ls.toolGuard.stop();
        var r = null;
        try { var rows = String(text || "").trim().split("\n"); r = JSON.parse(rows[rows.length - 1]); } catch (e) {}
        var cb = ls.toolProc.cb; ls.toolProc.cb = null;
        if (cb) {
            if (r && r.ok) cb(true, r);
            else cb(false, r && r.error ? r.error : ((ls.toolErr.text || "").trim().split("\n").pop() || ls.tx("el ayudante no respondió (¿python3?)", "helper didn't respond (python3?)")));
        }
        Qt.callLater(ls._toolNext);
    }
    function keptRanges() {
        var kept = [];
        ls.segs.forEach(function (g) {
            if (!g.on) return;
            var L = kept[kept.length - 1];
            if (L && Math.abs(L[1] - g.s) < 1e-6) L[1] = g.e; else kept.push([g.s, g.e]);
        });
        return kept;
    }
    function finishSave(job, okAll, msg) {
        ls.saving = false;
        if (!okAll) { ls.mp.toast(msg, true); return; }
        if (job.mainCur) {
            if (job.cutting && typeof ls.mp.reloadCurrent === "function") ls.mp.reloadCurrent(ls.mapT(job.mainPos).t, false);
            ls.mp.loadCurInfo();
        }
        ls.mp.toast(msg);
        if (job.cutting) {
            ls.openFor(job.p, "");
            ls.wasMainPlaying = false;
        } else {
            ls.savedVer = ls.ver;
            ls.hasTag = job.tgt !== "lrc" && job.res.text !== "";
            ls.hasLrc = job.tgt !== "tag" && job.res.text !== "";
        }
    }
    function lyricSteps(job) {
        var p = job.p, tgt = job.tgt, text = job.res.text, steps = [];
        var upsert = function (next, always) { return function (ok, d) { if (ok) ls.mp.upsertTracks(d.tracks); next(always || ok, d); }; };
        if (tgt !== "lrc") steps.push(function (next) {
            ls.mp.call("tags_write", { paths: [p], tags: { lyrics: text }, lrcSidecar: tgt === "tag" && ls.hasLrc ? "delete" : "" }, upsert(next, false));
        });
        // .lrc only: remove the embedded lyrics so they don't shadow the .lrc
        if (tgt === "lrc") steps.push(function (next) {
            ls.mp.call("tags_write", { paths: [p], tags: ls.hasTag ? { lyrics: "" } : {} }, upsert(next, true));
        });
        if (tgt !== "tag") steps.push(function (next) {
            ls.mp.call("lrc_save", { path: p, text: text }, function (ok, d) { next(ok, d); });
        });
        return steps;
    }
    function savedMessage(job) {
        var m = ls.tx("Guardado", "Saved");
        if (job.cutting) m += " · " + ls.tx("audio recortado", "audio trimmed");
        if (job.res.dropped) m += " · " + job.res.dropped + ls.tx(" líneas quitadas", " lines removed");
        return m;
    }
    function writeLyrics(job) {
        var steps = lyricSteps(job);
        var run = function (i) {
            if (i >= steps.length) { finishSave(job, true, savedMessage(job)); return; }
            steps[i](function (ok, d) {
                if (!ok) { finishSave(job, false, ls.tx("No se pudo guardar la letra: ", "Couldn't save the lyrics: ") + d); return; }
                run(i + 1);
            });
        };
        run(0);
    }
    function cutThenWrite(job) {
        ls.player.stop();
        ls.player.source = "";
        ls.runTool(["cut", job.p, JSON.stringify(keptRanges()), ls.backup ? "1" : "0"], function (ok, r) {
            if (ok) { writeLyrics(job); return; }
            ls.saving = false;
            ls.player.source = ls.mp.fileUrl(job.p);
            ls.mp.toast(ls.tx("No se pudo recortar el audio: ", "Couldn't trim the audio: ") + r, true);
        });
    }
    function save() {
        if (ls.saving || !ls.info || ls.loading) return;
        if (ls.info.writable === false) { ls.mp.toast(ls.tx("El archivo es de solo lectura", "The file is read-only"), true); return; }
        var job = { p: ls.path, cutting: ls.audioCut, res: ls.buildLrc(ls.audioCut), tgt: ls.target,
                    mainCur: ls.path === ls.mp.curPath, mainPos: ls.mp.posSec };
        ls.saving = true;
        if (job.cutting) cutThenWrite(job); else writeLyrics(job);
    }
    function importFile() {
        ls.mp.call("pick", { title: ls.tx("Importar letra", "Import lyrics"), kind: "lrc" }, function (ok, d) {
            if (!ok || d.status !== "ok") { if (ok && d.status === "nopicker") ls.mp.toast(ls.mp.noPickerMsg(), true); return; }
            ls.importPath(d.paths[0]);
        });
    }
    function importPath(f) {
        ls.mp.call("read_text", { path: f }, function (ok, txt) {
            if (!ok) { ls.mp.toast(txt, true); return; }
            ls.replaceLyrics(txt, ls.tx("Letra importada: ", "Lyrics imported: ") + ls.mp.baseName(f));
        });
    }
    function fetchOnline() {
        if (!ls.info || ls.fetching) return;
        var tg = ls.info.tags || {}, t = ls.mp.trackOf(ls.path) || {};
        var title = tg.title || t.t || "";
        if (!title) { ls.mp.toast(ls.tx("La canción no tiene título para buscar la letra", "The song has no title to search with"), true); return; }
        ls.fetching = true;
        ls.mp.call("lyrics_fetch", { title: title, artist: tg.artist || t.ar || "", album: tg.album || "", duration: ls.dur }, function (ok, d) {
            ls.fetching = false;
            if (!ok) { ls.mp.toast(ls.tx("No se pudo buscar la letra: ", "Lyrics search failed: ") + d, true); return; }
            if (!d.found) { ls.mp.toast(ls.tx("No se encontró letra para esta canción", "No lyrics found for this song"), true); return; }
            ls.replaceLyrics(d.synced || d.plain, d.synced ? ls.tx("Letra sincronizada de LRCLIB cargada", "Synced lyrics from LRCLIB loaded") : ls.tx("Letra de LRCLIB cargada (sin tiempos)", "Lyrics from LRCLIB loaded (no timestamps)"));
        });
    }
    function switchSource(s) {
        if (!ls.info || s === ls.src) return;
        var go = function () {
            ls.src = s;
            var text = s === "lrc" ? (ls.info.lrcText || "") : (ls.info.tags.lyrics || "");
            ls.hist = []; ls.fut = [];
            ls.loadText(text, false);
            ls.ver = 0; ls.verSeq = 0; ls.savedVer = 0;
        };
        if (ls.dirty) ls.askConfirm("source", go); else go();
    }
    function escapeKey() {
        if (ls.lti.activeFocus) { ls.lti.reload(); ls.forceActiveFocus(); }
        else if (ls.confirmKind !== "") ls.confirmKind = "";
        else if (ls.tool === "razor") ls.tool = "select";
        else if (ls.selCount() || ls.selSeg >= 0) ls.clearSel();
        else ls.requestClose();
    }
    function confirmYes() { var f = ls.confirmFn; ls.confirmKind = ""; ls.confirmFn = null; if (f) f(); }
}
