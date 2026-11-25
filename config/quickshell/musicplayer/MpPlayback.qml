import QtQuick
import QtMultimedia

Item {
    required property var mp

    function pushGsPos() {
        if (!mp.gs || typeof mp.gs.musicPosSec === "undefined") return;
        mp.gs.musicDurSec = mp.qIndex >= 0 ? mp._gsDur : 0;
        if (typeof mp.gs.musicPosExact !== "undefined") mp.gs.musicPosExact = mp.qIndex >= 0 ? mp.posSec : 0;
        mp.gs.musicPosSec = mp.qIndex >= 0 ? mp._gsPos : 0;
    }
    function onBadMedia(msg) {
        mp.toast(mp.tx("No se pudo reproducir: ", "Couldn't play: ") + mp.baseName(mp.curPath) + (msg ? " (" + msg + ")" : ""), true);
        mp.errStreak++;
        if (mp.errStreak < Math.min(mp.queue.length, 8) && mp.qIndex < mp.queue.length - 1) mp.badSkip.restart();
        else { mp.pendingPlay = false; mp.player.stop(); }
    }
    function loadIndex(i, autoplay, seek) {
        if (i < 0 || i >= mp.queue.length) return;
        mp.posSec = seek > 0 ? seek : 0;
        mp.qIndex = i;
        if (autoplay) mp.pushRecent(mp.queue[i]);
        mp.pendingSeek = seek > 0 ? seek : -1;
        mp.pendingPlay = !!autoplay;
        var u = mp.fileUrl(mp.queue[i]);
        if (mp.player.source.toString() === u) {
            mp.player.position = seek > 0 ? Math.round(seek * 1000) : 0;
            mp.pendingSeek = -1;
            if (autoplay) { mp.pendingPlay = false; mp.player.play(); }
        } else {
            mp.player.stop();
            mp.player.source = u;
        }
        mp.queueRev++;
    }
    function setQueue(paths, start, label, forceShuffle) {
        if (!paths.length) return;
        start = Math.max(0, Math.min(start || 0, paths.length - 1));
        mp.queueOrig = paths.slice();
        mp.queueLabel = label || "";
        if (forceShuffle !== undefined) mp.shuffle = forceShuffle;
        if (mp.shuffle) {
            var first = paths[start];
            var rest = paths.slice(0, start).concat(paths.slice(start + 1));
            mp.queue = [first].concat(mp.shuffled(rest));
            start = 0;
        } else mp.queue = paths.slice();
        mp.loadIndex(start, true, 0);
    }
    function playNext(paths) {
        if (!paths.length) return;
        if (mp.qIndex < 0) { mp.playPaths(paths, 0, ""); return; }
        var q = mp.queue.slice();
        Array.prototype.splice.apply(q, [mp.qIndex + 1, 0].concat(paths));
        mp.queue = q;
        mp.queueOrig = mp.queueOrig.concat(paths);
        mp.queueRev++;
        mp.toast(paths.length === 1 ? mp.tx("Sonará a continuación", "Playing next") : mp.songsLabel(paths.length) + mp.tx(" a continuación", " playing next"));
    }
    function addToQueue(paths) {
        if (!paths.length) return;
        if (mp.qIndex < 0) { mp.queue = paths.slice(); mp.queueOrig = paths.slice(); mp.loadIndex(0, false, 0); }
        else { mp.queue = mp.queue.concat(paths); mp.queueOrig = mp.queueOrig.concat(paths); mp.queueRev++; }
        mp.toast(mp.tx("Añadido a la cola: ", "Added to queue: ") + mp.songsLabel(paths.length));
        mp.saveState();
    }
    function removeFromQueue(indices) {
        indices = indices.slice().sort(function (a, b) { return b - a; });
        var q = mp.queue.slice(), cur = mp.qIndex, removedCur = false;
        for (var i = 0; i < indices.length; i++) {
            var k = indices[i];
            if (k < 0 || k >= q.length) continue;
            q.splice(k, 1);
            if (k < cur) cur--;
            else if (k === cur) removedCur = true;
        }
        var keep = {};
        q.forEach(function (p) { keep[p] = true; });
        mp.queueOrig = mp.queueOrig.filter(function (p) { return keep[p]; });
        mp.queue = q;
        if (!q.length) { mp.stopAll(); return; }
        if (removedCur) { mp.qIndex = -1; mp.loadIndex(Math.min(cur, q.length - 1), mp.playing, 0); }
        else { mp.qIndex = cur; mp.queueRev++; }
        mp.clearSel();
        mp.saveState();
    }
    function moveInQueue(from, to) {
        if (from === to || from < 0 || to < 0 || from >= mp.queue.length || to >= mp.queue.length) return;
        var q = mp.queue.slice();
        var x = q.splice(from, 1)[0];
        q.splice(to, 0, x);
        var c = mp.qIndex;
        if (from === c) c = to;
        else if (from < c && to >= c) c--;
        else if (from > c && to <= c) c++;
        mp.queue = q;
        mp.qIndex = c;
        mp.queueRev++;
        mp.saveState();
    }
    function clearQueue() {
        if (mp.qIndex >= 0 && mp.playing) { mp.queue = [mp.curPath]; mp.queueOrig = [mp.curPath]; mp.qIndex = 0; mp.queueRev++; }
        else mp.stopAll();
        mp.saveState();
    }
    function stopAll() {
        mp.player.stop();
        mp.player.source = "";
        mp.queue = []; mp.queueOrig = []; mp.qIndex = -1; mp.queueRev++; mp.posSec = 0;
        mp.saveState();
    }
    function togglePlay() {
        if (mp.qIndex < 0) {
            var list = mp.curItems.length ? mp.curItems : mp.songsView;
            if (list.length) mp.playPaths(list.map(function (t) { return t.p; }), 0, "");
            return;
        }
        if (mp.playing) mp.player.pause();
        else {
            if (mp.player.mediaStatus === MediaPlayer.EndOfMedia) mp.player.position = 0;
            if (mp.player.mediaStatus === MediaPlayer.NoMedia) mp.loadIndex(mp.qIndex, true, mp.posSec);
            else mp.player.play();
        }
    }
    function next(auto) {
        if (!mp.queue.length) return;
        if (mp.qIndex < mp.queue.length - 1) mp.loadIndex(mp.qIndex + 1, true, 0);
        else if (mp.repeatMode === "all") {
            if (mp.shuffle) { var c = mp.queue[mp.qIndex]; mp.queue = mp.shuffled(mp.queue); if (mp.queue[0] === c && mp.queue.length > 1) { mp.queue.push(mp.queue.shift()); } mp.queueRev++; }
            mp.loadIndex(0, true, 0);
        } else if (auto) { mp.player.stop(); mp.posSec = 0; mp.player.position = 0; }
    }
    function prev() {
        if (!mp.queue.length) return;
        if (mp.posSec > 3 || mp.qIndex === 0) { mp.seekTo(0); if (!mp.playing) mp.player.play(); return; }
        mp.loadIndex(mp.qIndex - 1, true, 0);
    }
    function onEnded() {
        if (mp.repeatMode === "one") { mp.player.position = 0; mp.posSec = 0; mp.player.play(); mp.mprisPush(false, true); return; }
        mp.next(true);
    }
    function seekTo(s) {
        s = Math.max(0, Math.min(s, mp.durSec > 0 ? mp.durSec - 0.25 : s));
        mp.player.position = Math.round(s * 1000);
        mp.posSec = s;
        mp.mprisPush(false, true);
    }
    function reloadCurrent(seek, play) {
        if (mp.qIndex < 0) return;
        mp.player.stop();
        mp.player.source = "";
        mp.loadIndex(mp.qIndex, !!play, seek > 0 ? seek : 0);
    }
    function toggleShuffle() {
        var on = !mp.shuffle;
        mp.shuffle = on;
        if (mp.qIndex < 0 || mp.queue.length < 2) return;
        var c = mp.queue[mp.qIndex];
        if (on) {
            mp.queueOrig = mp.queue.slice();
            var rest = mp.queue.slice(0, mp.qIndex).concat(mp.queue.slice(mp.qIndex + 1));
            mp.queue = [c].concat(mp.shuffled(rest));
            mp.qIndex = 0;
        } else {
            var base = mp.queueOrig.length ? mp.queueOrig.slice() : mp.queue.slice();
            var seen = {};
            base.forEach(function (p) { seen[p] = true; });
            mp.queue.forEach(function (p) { if (!seen[p]) base.push(p); });
            mp.queue = base;
            mp.qIndex = Math.max(0, base.indexOf(c));
        }
        mp.queueRev++;
        mp.saveState();
    }
    function saveState() { if (mp.inited) mp.stateTimer.restart(); }
    function restoreState(st) {
        if (mp.qIndex >= 0 || !st || !st.queue || !st.queue.length) return;
        var ok = st.queue.filter(function (p) { return !!mp.tmap[p]; });
        if (!ok.length) return;
        var curP = st.queue[st.index] || "";
        mp.queue = ok;
        mp.queueOrig = (st.queueOrig || ok).filter(function (p) { return !!mp.tmap[p]; });
        mp.queueLabel = st.label || "";
        var i = ok.indexOf(curP);
        mp.loadIndex(i >= 0 ? i : 0, false, i >= 0 ? (st.pos || 0) : 0);
    }
}
