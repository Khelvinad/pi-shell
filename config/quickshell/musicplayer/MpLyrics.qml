import QtQuick
import "../services/lyrics-tr-plan.js" as LyrPlan

Item {
    required property var mp

    function loadCurInfo() {
        var p = mp.curPath;
        if (!p) { mp.curInfo = null; mp.lyr = { synced: false, lines: [] }; return; }
        mp.call("track_get", { path: p }, function (ok, d) {
            if (p !== mp.curPath) return;
            if (!ok) { mp.curInfo = null; mp.lyr = { synced: false, lines: [] }; return; }
            mp.curInfo = d;
            mp.lyr = mp.pickLyrics(d);
            if (mp.tmap[p] && mp.tmap[p].loose) {
                var o = mp.tmap[p];
                // new object: if the same one is mutated, bindings on `cur` don't notice
                mp.tmap[p] = Object.assign({}, o, {
                    t: d.tags.title || o.t, ar: d.tags.artist, al: d.tags.album, aa: d.tags.albumartist,
                    art: d.art || d.folderArt || "", dur: d.duration, n: parseInt(d.tags.track) || 0,
                    lyr: !!(d.tags.lyrics || d.lrcText)
                });
                mp.libRev++;
                mp.mprisPush();
            }
        });
    }
    function pickLyrics(d) {
        var a = mp.parseLrc(d.tags ? d.tags.lyrics : "");
        var b = mp.parseLrc(d.lrcText || "");
        if (b.synced && !a.synced) return b;
        if (a.lines.length) return a;
        return b;
    }
    function parseLrc(text) {
        text = (text || "").replace(/\r/g, "");
        if (!text.trim()) return { synced: false, lines: [] };
        var rx = /\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]/g;
        var offset = 0;
        var mo = text.match(/\[offset:\s*([+-]?\d+)\s*\]/i);
        if (mo) offset = parseInt(mo[1], 10) / 1000;
        var out = [], plain = [], any = false;
        var rows = text.split("\n");
        for (var i = 0; i < rows.length; i++) {
            var row = rows[i];
            var stamps = [], m;
            rx.lastIndex = 0;
            var last = 0;
            while ((m = rx.exec(row)) !== null) {
                if (m.index !== last) break;
                var frac = m[3] ? parseInt(m[3], 10) / Math.pow(10, m[3].length) : 0;
                stamps.push(parseInt(m[1], 10) * 60 + parseInt(m[2], 10) + frac);
                last = rx.lastIndex;
            }
            if (stamps.length) {
                any = true;
                var txt = row.substring(last).replace(/<\d+:\d+(?:\.\d+)?>/g, "").trim();
                for (var j = 0; j < stamps.length; j++) out.push({ t: Math.max(0, stamps[j] - offset), s: txt });
            } else if (!/^\[[a-z]+:.*\]$/i.test(row.trim())) {
                plain.push({ t: -1, s: row.trim() });
            }
        }
        if (any) {
            out.sort(function (x, y) { return x.t - y.t; });
            return { synced: true, lines: out };
        }
        while (plain.length && !plain[0].s) plain.shift();
        while (plain.length && !plain[plain.length - 1].s) plain.pop();
        return { synced: false, lines: plain };
    }
    function stripLrc(text) {
        return (text || "").split("\n").filter(function (l) { return !/^\s*\[[a-z]+:.*\]\s*$/i.test(l); })
            .map(function (l) { return l.replace(/\[\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?\]/g, "").replace(/<\d+:\d+(?:\.\d+)?>/g, "").trim(); }).join("\n").trim();
    }
    function setLyrFull(on) {
        if (on === mp.lyrFull) return;
        mp.lyrFull = on;
        Qt.callLater(mp.refocus);
    }
    function fsCavaStart() {
        mp.fsCavaLastTs = Date.now();
        if (mp.fsCavaProc.running) { mp.fsCavaProc.running = false; return; }
        mp.fsCavaProc.running = true;
    }
    function lyrTrReset() {
        ++mp.lyrTrSeq;
        mp.lyrTrBusy = false;
        mp.lyrTrHoldUntil = 0;
        mp.lyrTrItems = mp.lyrTrMode === "off" ? [] : LyrPlan.items(mp.lyr.lines || [], mp.lyrTrContext);
        mp.lyrTr = LyrPlan.fresh(mp.lyrTrItems);
        mp.lyrTrPump();
    }
    function lyrTrPump() {
        if (mp.lyrTrMode === "off" || mp.lyrTrBusy || !mp.lyrTrItems.length || Date.now() < mp.lyrTrHoldUntil) return;
        var idx = LyrPlan.next(mp.lyrTr, mp.lyrTrItems, mp.lyrIndex, mp.lyr.synced, mp.lyrTrUsed, mp.lyr.lines || []);
        if (!idx.length) return;
        var seq = mp.lyrTrSeq;
        mp.lyrTrBusy = true;
        mp.call("lyrics_translate", { items: idx.map(function (i) { return mp.lyrTrItems[i]; }), target: mp.lyrTrLang, engine: mp.lyrTrEngine }, function (ok, d) {
            if (seq !== mp.lyrTrSeq) return;
            mp.lyrTrBusy = false;
            if (ok && !(d && d.tr && d.tr.length === idx.length)) { ok = false; d = "bad reply"; }
            var st = mp.gs ? mp.gs.lyricsTrStatusOf(ok, d) : (ok ? "ok" : "error");
            if (mp.gs) mp.gs.musicLyricsTrStatus = st;
            if (!ok) {
                mp.lyrTrHoldUntil = Date.now() + LyrPlan.RETRY_MS;
                var msg = st === "missing"
                    ? mp.tx("Instala deep_translator en Ajustes → Música para traducir letras", "Install deep_translator in Settings → Music to translate lyrics")
                    : st === "both"
                    ? mp.tx("Google te está bloqueando y se agotó el límite diario de MyMemory: inténtalo más tarde", "Google is blocking you and MyMemory's daily limit is used up: try again later")
                    : st === "quota"
                    ? mp.tx("Se agotó el límite diario de MyMemory", "MyMemory's daily limit is used up")
                    : st === "google"
                    ? mp.tx("Google bloqueó la traducción: prueba el motor Automático o MyMemory", "Google blocked the translation: try the Automatic or MyMemory engine")
                    : mp.tx("No se pudo traducir la letra", "Couldn't translate the lyrics");
                if (msg !== mp.lyrTrErr) { mp.lyrTrErr = msg; mp.toast(msg, true); }
                return;
            }
            mp.lyrTrErr = "";
            if (d.engine === "google" || d.engine === "mymemory") mp.lyrTrUsed = d.engine;
            mp.lyrTr = LyrPlan.merge(mp.lyrTr, idx, d.tr || []);
            Qt.callLater(mp.lyrTrPump);
        });
    }
    function lyrTrAt(i) {
        var t = mp.lyrTr[i], L = mp.lyr.lines || [];
        if (!t || i < 0 || i >= L.length) return "";
        return t.toLowerCase() === String(L[i].s).toLowerCase() ? "" : t;
    }
    function lyrShown(i, orig) {
        if (mp.lyrTrMode === "replace" || mp.lyrTrMode === "inv") { var t = mp.lyrTr[i]; if (t) return t; }
        return orig;
    }
    function lyrSubAt(i) {
        if (mp.lyrTrMode === "sub") return mp.lyrTrAt(i);
        if (mp.lyrTrMode !== "inv" || mp.lyrTrAt(i) === "") return "";
        return String((mp.lyr.lines || [])[i].s);
    }
    function springStep(x, v, w, dt) {
        v += (-w * w * x - 2 * w * v) * dt;
        return [x + v * dt, v];
    }
    function mprisPush(full, seeked) {
        if (!mp.backend._ready && !full) return;
        var t = mp.cur;
        mp.call("mpris", {
            status: mp.qIndex < 0 ? "Stopped" : (mp.playing ? "Playing" : "Paused"),
            loop: mp.repeatMode === "one" ? "Track" : mp.repeatMode === "all" ? "Playlist" : "None",
            shuffle: mp.shuffle, volume: mp.volume,
            title: t ? t.t : "", artist: t ? mp.artistOf(t) : "", album: t ? (t.al || "") : "",
            albumartist: t ? (t.aa || "") : "", art: t ? (t.art || "") : "", path: mp.curPath,
            track: t ? (t.n || 0) : 0, len: Math.round(mp.durSec * 1e6), pos: Math.round(mp.posSec * 1e6),
            canNext: mp.canNext, canPrev: mp.canPrev, seeked: !!seeked,
            lyrics: mp.qIndex >= 0 ? mp.lyrText : "", lyricsSynced: mp.qIndex >= 0 && mp.lyr.synced,
            lyricLine: mp.qIndex >= 0 ? mp.lyrLine : "", lyricIndex: mp.qIndex >= 0 ? mp.lyrIndex : -1
        });
    }
    function fmtLrcTime(t) {
        var cs = Math.max(0, Math.round(t * 100));
        var m = Math.floor(cs / 6000), s = Math.floor(cs / 100) % 60, c = cs % 100;
        return "[" + (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s + "." + (c < 10 ? "0" : "") + c + "]";
    }
    function pushGsLyrics(all) {
        if (!mp.gs || typeof mp.gs.musicLyricIndex === "undefined") return;
        var has = mp.qIndex >= 0;
        if (all) {
            mp.gs.musicLyricsPath = has ? mp.curPath : "";
            mp.gs.musicLyricsSynced = has && mp.lyr.synced;
            mp.gs.musicLyrics = has ? (mp.lyr.lines || []).map(function (l) { return { t: l.t, s: l.s }; }) : [];
        }
        mp.gs.musicLyricIndex = has ? mp.lyrIndex : -1;
    }
    function onMpris(o) {
        var a = o.action;
        if (a === "PlayPause") mp.togglePlay();
        else if (a === "Play") { if (!mp.playing) mp.togglePlay(); }
        else if (a === "Pause") mp.player.pause();
        else if (a === "Stop") { mp.player.stop(); mp.posSec = 0; }
        else if (a === "Next") mp.next(false);
        else if (a === "Previous") mp.prev();
        else if (a === "Seek") mp.seekBy(o.value);
        else if (a === "SetPosition") mp.seekTo(o.value);
        else if (a === "Loop") mp.repeatMode = o.value === "Track" ? "one" : o.value === "Playlist" ? "all" : "off";
        else if (a === "Shuffle") { if (!!o.value !== mp.shuffle) mp.toggleShuffle(); }
        else if (a === "Volume") mp.setVolume(o.value);
        else if (a === "Raise") { if (mp.gs) { if (typeof mp.gs.openMusicHere === "function") mp.gs.openMusicHere(); else mp.gs.musicPlayerOpen = true; } }
        else if (a === "Quit") { mp.player.stop(); if (mp.gs) mp.gs.musicPlayerOpen = false; }
        else if (a === "Open") mp.openExternal([o.value]);
    }
}
