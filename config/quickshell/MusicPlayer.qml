import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Io
import "i18n/apps.js" as AppStrings
import "services/lyrics-tr-plan.js" as LyrPlan
import "settingsapp" as SettingsApp
import "appkit"
import "musicplayer"

MpCore {
    id: mp
    property alias fsCavaRetry: fsCavaRetry
    property alias backend: backend
    property alias badSkip: badSkip
    property alias fsCavaProc: fsCavaProc
    property alias impCloseTimer: impCloseTimer
    property var lyrSync: null
    property alias player: player
    property alias stateTimer: stateTimer
    property var menuCol: null
    property var searchField: null
    property var albumHero: null
    property var artistHero: null
    property var collectionHero: null
    property var playlistHero: null
    property var queueHero: null
    property var searchHero: null
    property var searchSongsHero: null
    property var songsHero: null
    readonly property var mpRef: mp
    property alias numRx: numRx
    property var rootBg: null
    property var lyricSync: null
    toastMs: 3800

    title: tx("Música", "Music")
    visible: gs ? (gs.musicPlayerOpen || (uiDrop && !uiFlushed)) : true
    width: 1260
    height: 800
    minimumWidth: 880
    minimumHeight: 560

    onClosing: (close) => { if (mp.gs) { close.accepted = false; mp.gs.musicPlayerOpen = false; } }
    onVisibleChanged: {
        if (!visible) uiKeep.restart();
        if (!visible && gs && gs.musicPlayerOpen) gs.musicPlayerOpen = false;
        if (visible) { takeExternal(); Qt.callLater(mp.refocus); }
    }

    function fmtTime(s) {
        s = Math.max(0, Math.floor(s || 0));
        var h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), x = s % 60;
        return (h > 0 ? h + ":" + (m < 10 ? "0" : "") : "") + m + ":" + (x < 10 ? "0" : "") + x;
    }
    function fmtLong(s) {
        s = Math.round(s || 0);
        var h = Math.floor(s / 3600), m = Math.round((s % 3600) / 60);
        if (h > 0) return h + " h " + m + " min";
        return m + " min";
    }
    function fmtSize(b) {
        if (!b || b < 0) return "—";
        var u = ["B", "KB", "MB", "GB"], i = 0;
        while (b >= 1024 && i < u.length - 1) { b /= 1024; i++; }
        return (b >= 100 || i === 0 ? b.toFixed(0) : b.toFixed(1)) + " " + u[i];
    }
    function nSongs(n, one, many) { return songsLabel(n) + " " + (n === 1 ? one : many); }
    function songsLabel(n) { return n === 1 ? tx("1 canción", "1 song") : n + " " + tx("canciones", "songs"); }
    function urlToPath(u) {
        var s = u.toString();
        if (s.indexOf("file://") !== 0) return "";
        s = s.substring(7);
        if (s.charAt(0) !== "/") s = s.substring(s.indexOf("/"));
        try { return decodeURIComponent(s); } catch (e) { return s; }
    }
    function baseName(p) { var s = (p || "").replace(/\/+$/, ""); return s.substring(s.lastIndexOf("/") + 1); }
    function dirName(p) { var s = (p || "").replace(/\/+$/, ""); var i = s.lastIndexOf("/"); return i <= 0 ? "/" : s.substring(0, i); }
    function prettyPath(p) { return home && p && (p === home || p.indexOf(home + "/") === 0) ? "~" + p.substring(home.length) : p; }
    function extOf(p) { var b = baseName(p); var i = b.lastIndexOf("."); return i > 0 ? b.substring(i + 1).toLowerCase() : ""; }
    readonly property var audioExts: ["mp3", "flac", "m4a", "mp4", "aac", "alac", "ogg", "oga", "opus", "wav", "aif", "aiff", "wma", "ape", "wv", "mpc"]
    function isAudio(p) { return audioExts.indexOf(extOf(p)) >= 0; }
    function isImage(p) { return ["jpg", "jpeg", "png", "webp", "bmp"].indexOf(extOf(p)) >= 0; }
    function isPlaylistFile(p) { return ["m3u", "m3u8"].indexOf(extOf(p)) >= 0; }
    function artistOf(t) { return t ? (t.ar || t.aa || tx("Artista desconocido", "Unknown artist")) : ""; }
    function albumArtistOf(t) { return t ? (t.aa || t.ar || tx("Artista desconocido", "Unknown artist")) : ""; }
    function shuffled(a) {
        a = a.slice();
        for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var x = a[i]; a[i] = a[j]; a[j] = x; }
        return a;
    }
    function uid() { return Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36); }

    JsonBackend {
        id: backend
        script: Qt.resolvedUrl("scripts/music_backend.py")
        routedEvents: ["mpris"]
        onEvent: (o) => mp.onMpris(o)
        onRestarted: mp.mprisPush(true)
        onFailed: (err) => mp.toast(err, true)
    }
    function call(cmd, args, cb, onEv) { return backend.call(cmd, args, cb, onEv); }

    readonly property real wheelStep: px(150)

    property real   ppProg: playerOpen ? 1 : 0
    Behavior on ppProg { NumberAnimation { duration: 340; easing.type: Easing.InOutCubic } }

    function savePrefs() { if (prefsLoaded) prefsTimer.restart(); }
    Timer {
        id: prefsTimer
        interval: 700
        onTriggered: mp.call("prefs_save", { prefs: {
            volume: mp.volume, muted: mp.muted, shuffle: mp.shuffle, repeat: mp.repeatMode,
            sortKey: mp.sortKey, sortAsc: mp.sortAsc, importMode: mp.importMode, dlFormat: mp.dlFormat, dlSynced: mp.dlSynced,
            panelTab: mp.panelTab, recent: mp.recent.slice(0, 60),
            view: ["home", "explore", "songs", "albums", "artists", "playlists"].indexOf(mp.view) >= 0 ? mp.view : "home"
        } })
    }
    onVolumeChanged: { savePrefs(); mprisPush(); }
    onMutedChanged: savePrefs()
    onShuffleChanged: { savePrefs(); mprisPush(); }
    onRepeatModeChanged: { savePrefs(); mprisPush(); }
    onSortKeyChanged: savePrefs()
    onSortAscChanged: savePrefs()
    onImportModeChanged: savePrefs()
    onPanelTabChanged: savePrefs()

    Component.onCompleted: { init(); syncUi(); }
    Component.onDestruction: {
        if (gs && typeof gs.musicPosSec !== "undefined") { gs.musicPosSec = 0; gs.musicDurSec = 0; }
        if (gs && typeof gs.musicPlaying !== "undefined") gs.musicPlaying = false;
        if (gs && typeof gs.musicLyricIndex !== "undefined") {
            gs.musicLyrics = []; gs.musicLyricsSynced = false; gs.musicLyricsPath = ""; gs.musicLyricIndex = -1;
        }
    }

    function onlineCheck() { call("online_status", {}, function (ok, d) { if (ok) onlineAvail = !!d.available; }); }
    function onlineCancel(it) { var c = dl[it.id]; if (c && c.rid) call("online_cancel", { target: c.rid }); }
    function artistsText(it) { return (it.artists || []).join(", "); }

    function trackOf(p) { var _r = libRev; return tmap[p] || null; }
    function tracksOf(paths) { var _r = libRev; var out = []; for (var i = 0; i < paths.length; i++) { var t = tmap[paths[i]]; if (t) out.push(t); } return out; }

    readonly property bool isLibView: view === "songs" || view === "albums" || view === "artists" || view === "playlists"
    onViewChanged: { clearSel(); savePrefs(); if (isLibView) libTab = view; }
    onViewArgChanged: clearSel()
    onSearchChanged: clearSel()

    readonly property bool isDetail: view === "album" || view === "artist" || view === "playlist" || view === "collection"
    readonly property bool canBack: navStack.length > 0 || isDetail || view === "queue" || view === "search"

    function cmpStr(a, b) { return (a || "￿").localeCompare(b || "￿", undefined, { numeric: true, sensitivity: "base" }); }
    function albumOrder(a, b) { return (a.dn || 0) - (b.dn || 0) || (a.n || 0) - (b.n || 0) || cmpStr(a.t, b.t); }
    function albumKeyOf(t) { return (albumArtistOf(t).toLowerCase() + "\u0001" + (t.al || "").toLowerCase()); }

    MpViews { id: views; mp: mpRef }
    property alias albumData: views.albumData
    property alias artistData: views.artistData
    readonly property var songsView: sortTracks(filterTracks(tracks, search), sortKey, sortAsc)
    property alias albumsView: views.albumsView
    property alias artistsView: views.artistsView
    readonly property var curAlbum: view === "album" && viewArg ? (albumData.map[viewArg] || null) : null
    readonly property var curArtist: view === "artist" && viewArg ? (artistData.map[viewArg] || null) : null
    readonly property var curPlaylist: { var _p = plRev; return view === "playlist" && viewArg ? playlistById(viewArg) : null; }
    property alias curArtistAlbums: views.curArtistAlbums
    property alias curItems: views.curItems
    readonly property bool ordered: (view === "playlist" || view === "queue") && search.trim() === ""

    readonly property bool listMode: ["songs", "album", "artist", "playlist", "queue", "collection"].indexOf(view) >= 0
                                     || (view === "search" && (searchTab === "all" || searchTab === "songs"))
    readonly property bool gridAlbums: view === "albums" || (view === "search" && searchTab === "albums")
    readonly property bool gridArtists: view === "artists" || (view === "search" && searchTab === "artists")
    readonly property bool gridLists: view === "playlists" || (view === "search" && searchTab === "playlists")
    readonly property bool searchBlank: view === "search" && search.trim() === ""
    readonly property bool searchHasOther: view === "search" && searchTab === "all" && (albumsView.length + artistsView.length + playlistsView.length) > 0
    readonly property real cardW: px(172)
    readonly property real cardH: px(244)

    property alias searchSongs: views.searchSongs
    property alias playlistsView: views.playlistsView

    function decadeName(d) { return lang === "es" ? "Años " + (d >= 2000 ? d : String(d).substring(2)) : d + "s"; }

    property alias genreData: views.genreData
    property alias decadeData: views.decadeData
    property alias mixes: views.mixes
    readonly property var quickPicks: { var _r = libRev; return shuffled(tracks).slice(0, 12); }
    property alias recentTracks: views.recentTracks
    readonly property var addedTracks: sortTracks(tracks, "added", true).slice(0, 20)
    property alias newAlbums: views.newAlbums
    property alias collection: views.collection
    readonly property var curAlbumObj: { var _r = libRev; return cur && cur.al ? (albumData.map[albumKeyOf(cur)] || null) : null; }
    readonly property var curArtistObj: { var _r = libRev; return cur ? (artistData.map[albumArtistOf(cur).toLowerCase()] || null) : null; }
    property alias curArtistRest: views.curArtistRest
    property alias curArtistOtherAlbums: views.curArtistOtherAlbums

    readonly property int selCount: { var _s = selRev; return Object.keys(selIdx).length; }
    function clearSel() { selIdx = ({}); selAnchor = -1; selRev++; }
    function isSel(i) { var _s = selRev; return selIdx[i] === true; }
    function selectAll() { var m = {}; for (var i = 0; i < curItems.length; i++) m[i] = true; selIdx = m; selRev++; }
    function selIndices() { var _s = selRev; return Object.keys(selIdx).map(Number).filter(function (i) { return i < mp.curItems.length; }).sort(function (a, b) { return a - b; }); }
    function selPaths() { var it = curItems; return selIndices().map(function (i) { return it[i].p; }); }

    readonly property string curPath: qIndex >= 0 && qIndex < queue.length ? queue[qIndex] : ""
    readonly property var    cur: { var _r = libRev; return curPath ? (tmap[curPath] || null) : null; }
    readonly property bool   playing: player.playbackState === MediaPlayer.PlayingState
    readonly property real   durSec: (player.duration > 0 && curPath !== "" && player.source.toString() === fileUrl(curPath))
                                     ? player.duration / 1000 : (cur ? cur.dur || 0 : 0)
    readonly property real   pct: durSec > 0 ? Math.min(1, posSec / durSec) : 0
    readonly property bool   canNext: queue.length > 0 && (qIndex < queue.length - 1 || repeatMode === "all")
    readonly property bool   canPrev: queue.length > 0

    onPlayingChanged: {
        if (gs && typeof gs.musicPlaying !== "undefined") gs.musicPlaying = playing;
        mprisPush();
    }
    onCurPathChanged: { loadCurInfo(); mprisPush(); saveState(); }
    readonly property int _gsPos: Math.floor(posSec)
    readonly property int _gsDur: Math.round(durSec)
    on_GsPosChanged: pushGsPos()
    on_GsDurChanged: pushGsPos()
    onQIndexChanged: { pushGsPos(); if (qIndex < 0) pushGsLyrics(true); }
    onCanNextChanged: mprisPush()

    MediaPlayer {
        id: player
        audioOutput: AudioOutput {
            id: audioOut
            volume: mp.muted ? 0 : mp.volume * mp.volume
        }
        onPositionChanged: if (!mp.seekDragging) mp.posSec = player.position / 1000
        onMediaStatusChanged: {
            if (mediaStatus === MediaPlayer.LoadedMedia || mediaStatus === MediaPlayer.BufferedMedia) {
                if (mp.pendingSeek >= 0) { player.position = Math.round(mp.pendingSeek * 1000); mp.pendingSeek = -1; }
                if (mp.pendingPlay) { mp.pendingPlay = false; player.play(); playKick.restart(); }
                mp.errStreak = 0;
            } else if (mediaStatus === MediaPlayer.EndOfMedia) {
                mp.onEnded();
            } else if (mediaStatus === MediaPlayer.InvalidMedia) {
                mp.onBadMedia();
            }
        }
        onErrorOccurred: (err, msg) => { console.warn("[music] " + msg); mp.onBadMedia(msg); }
    }
    Timer { id: playKick; interval: 60; repeat: false; onTriggered: if (player.playbackState !== MediaPlayer.PlayingState && mp.queue.length > 0 && player.mediaStatus !== MediaPlayer.NoMedia && player.mediaStatus !== MediaPlayer.InvalidMedia) player.play() }
    Timer { id: badSkip; interval: 700; onTriggered: mp.next(true) }

    function playPaths(paths, start, label) { setQueue(paths, start, label); }
    function shufflePaths(paths, label) { if (paths.length) setQueue(paths, Math.floor(Math.random() * paths.length), label, true); }
    function seekBy(d) { if (qIndex >= 0) seekTo(posSec + d); }
    function cycleRepeat() { repeatMode = repeatMode === "off" ? "all" : repeatMode === "all" ? "one" : "off"; }
    function setVolume(v) { volume = Math.max(0, Math.min(1, v)); if (volume > 0) muted = false; }

    Timer {
        id: stateTimer
        interval: 1200
        onTriggered: mp.call("state_save", { state: {
            queue: mp.queue, queueOrig: mp.queueOrig, index: mp.qIndex, pos: mp.posSec, label: mp.queueLabel
        } })
    }
    Timer { interval: 10000; repeat: true; running: mp.playing; onTriggered: mp.saveState() }

    property var  lyr: ({ synced: false, lines: [] })
    onPosSecChanged: {
        if (!lyr.synced) { if (lyrIndex !== -1) lyrIndex = -1; return; }
        var L = lyr.lines, t = posSec + 0.15, lo = 0, hi = L.length - 1, ans = -1;
        while (lo <= hi) { var mid = (lo + hi) >> 1; if (L[mid].t <= t) { ans = mid; lo = mid + 1; } else hi = mid - 1; }
        if (ans !== lyrIndex) lyrIndex = ans;
    }
    onLyrChanged: lyrIndex = -1

    property real uiVis: lyrFull ? 0 : 1
    Behavior on uiVis { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }

    readonly property bool fsCavaOn:        gs ? gs.musicFsCavaEnabled : false
    readonly property real fsCavaHeight:    gs ? gs.musicFsCavaHeight : 0.33
    readonly property real fsCavaIntensity: gs ? gs.musicFsCavaIntensity : 1
    readonly property int  fsCavaWaves:     gs ? gs.musicFsCavaWaves : 3
    readonly property int  fsCavaFps:       gs ? gs.musicFsCavaFps : 40
    readonly property bool fsCavaWanted: fsCavaOn && lyrFull && visible
    onFsCavaWantedChanged: {
        if (fsCavaWanted) fsCavaStart();
        else { fsCavaRetry.stop(); fsCavaProc.running = false; fsCava = []; }
    }
    onFsCavaFpsChanged: if (fsCavaProc.running) fsCavaProc.running = false
    Timer { id: fsCavaRetry; interval: 450; onTriggered: if (mp.fsCavaWanted) mp.fsCavaStart() }
    Timer {
        interval: 1500; repeat: true
        running: mp.fsCavaWanted && mp.playing
        onTriggered: {
            if (Date.now() - mp.fsCavaLastTs < 3000) return;
            mp.fsCavaLastTs = Date.now();
            if (fsCavaProc.running) fsCavaProc.running = false; else mp.fsCavaStart();
        }
    }
    FsCavaProcess { id: fsCavaProc; mp: mpRef }

    readonly property string lyrTrMode: gs ? gs.musicLyricsTrMode : "off"
    readonly property string lyrTrLang: gs ? gs.musicLyricsTrTarget : "en"
    readonly property string lyrTrEngine: gs ? gs.musicLyricsTrEngine : "auto"
    readonly property bool   lyrTrContext: gs ? gs.musicLyricsTrContext : true
    property string lyrTrUsed: lyrTrEngine === "google" ? "google" : ""
    Timer { id: lyrTrDebounce; interval: 200; onTriggered: mp.lyrTrReset() }
    Timer { interval: 5000; repeat: true; running: mp.lyrTrMode !== "off" && mp.lyrTrItems.length > 0; onTriggered: mp.lyrTrPump() }
    onLyrTrChanged: if (gs && typeof gs.musicLyricsTr !== "undefined") gs.musicLyricsTr = qIndex >= 0 ? lyrTr : []
    onLyrTrModeChanged: { lyrTrErr = ""; lyrTrDebounce.restart(); }
    onLyrTrLangChanged: { lyrTrErr = ""; lyrTrDebounce.restart(); }
    onLyrTrEngineChanged: { lyrTrErr = ""; lyrTrUsed = lyrTrEngine === "google" ? "google" : ""; lyrTrDebounce.restart(); }
    onLyrTrContextChanged: { lyrTrErr = ""; lyrTrDebounce.restart(); }
    Connections {
        target: mp
        function onLyrChanged() { mp.lyrTr = []; mp.lyrTrItems = []; lyrTrDebounce.restart(); }
        function onLyrIndexChanged() { mp.lyrTrPump(); }
    }

    readonly property real lyrMotionMs: 380

    NumberAnimation on wavePhase {
        from: 0; to: Math.PI * 2; duration: 1600; loops: Animation.Infinite
        running: mp.visible && mp.playing
    }

    onDurSecChanged: mprisPush()
    onCurChanged: mprisPush()

    readonly property string lyrText: {
        var L = lyr.lines || [];
        if (!L.length) return "";
        var out = [];
        for (var i = 0; i < L.length; i++) out.push(lyr.synced ? fmtLrcTime(L[i].t) + L[i].s : L[i].s);
        return out.join("\n");
    }
    readonly property string lyrLine: lyr.synced && lyrIndex >= 0 && lyrIndex < lyr.lines.length ? lyr.lines[lyrIndex].s : ""
    onLyrIndexChanged: { mprisPush(); pushGsLyrics(false); }
    onLyrTextChanged: { mprisPush(); pushGsLyrics(true); }

    Connections {
        target: mp.gs || null
        ignoreUnknownSignals: true
        function onMusicPlayerReqChanged() { mp.takeExternal(); }
    }

    function playlistById(id) { for (var i = 0; i < playlists.length; i++) if (playlists[i].id === id) return playlists[i]; return null; }
    readonly property var likedSet: {
        var _p = plRev, m = {};
        var pl = playlistById("liked");
        if (pl) pl.tracks.forEach(function (p) { m[p] = true; });
        return m;
    }
    function isLiked(p) { return likedSet[p] === true; }
    function editPlaylist(id, fn) { var pl = playlistById(id); if (pl) { fn(pl); savePlaylists(); } }
    function plDuration(pl) { var _r = libRev; var s = 0; tracksOf(pl ? pl.tracks : []).forEach(function (t) { s += t.dur || 0; }); return s; }
    function sumDur(list) { var s = 0; for (var i = 0; i < list.length; i++) s += list[i].dur || 0; return s; }

    function noPickerMsg() { return tx("No hay selector de archivos: instala zenity, kdialog o yad (o arrastra los archivos a la ventana)", "No file picker found: install zenity, kdialog or yad (or drag files onto the window)"); }

    readonly property bool impBusy: impState === "picking" || impState === "copying"
    Timer {
        id: impCloseTimer
        interval: 2200
        onTriggered: if (mp.impState === "done" && mp.impKind === "ok" && !mp.impHover) mp.impOpen = false
    }

    function closeDlg() { dlgKind = ""; dlgCb = null; Qt.callLater(mp.refocus); }
    function addToDlg(paths) { if (!paths.length) return; dlgPaths = paths; dlgTitle = tx("Añadir a una lista", "Add to playlist"); dlgKind = "addto"; }

    readonly property var menuGroups: {
        var g = [[]];
        for (var i = 0; i < menuItems.length; i++) { if (menuItems[i].sep) g.push([]); else g[g.length - 1].push(menuItems[i]); }
        return g.filter(function (x) { return x.length > 0; });
    }

    readonly property bool edMulti: edPaths.length > 1
    readonly property string mixedVal: "\u0000"
    readonly property var edFields: ["title", "artist", "album", "albumartist", "genre", "year", "track", "tracktotal", "disc", "disctotal", "composer", "comment"]

    function edResetCover() { edCoverMode = "keep"; edCoverFile = ""; edCoverShown = edCoverOrig; edCoverMixed = edCoverMixedOrig; }
    function edSetCover(p) { edCoverMode = "set"; edCoverFile = p; edCoverShown = p; edCoverMixed = false; }
    function edRemoveCover() { edCoverMode = "remove"; edCoverFile = ""; edCoverShown = ""; edCoverMixed = false; }
    function edFieldValue(f) { var it = edFieldItems[f]; return it ? it.text.trim() : ""; }

    readonly property bool lsOpen: !!lyrSync && lyrSync.open

    function refocus() { if (ui) ui.forceActiveFocus(); }

    readonly property bool sideCompact: width < px(1040) || railCollapsed
    Spring { mp: mpRef; id: railSpring; token: "spatialDefault"; eps: 0.1; target: mp.sideCompact ? mp.px(96) : mp.px(236) }
    readonly property real sideW: railSpring.value
    readonly property real railE: Math.max(0, Math.min(1, (sideW - px(96)) / px(140)))
    readonly property real topH: px(80)
    readonly property real barH: px(96)

    MpShortcuts { mp: mpRef }
    readonly property bool modal: menuOpen || dlgKind !== "" || impOpen || edOpen || lsOpen

    // UI (~185 MB) is destroyed on close while music plays; one empty frame lets the scene graph free it
    property var ui: null
    readonly property bool uiHold: lsOpen || edOpen || impBusy
    readonly property bool uiDrop: !!gs && !gs.musicPlayerOpen && !!gs.musicPlaying && !uiHold
    property bool uiFlushed: false
    readonly property bool uiWanted: uiHold || (!uiDrop && (visible || uiKeep.running))
    onUiDropChanged: { uiFlushed = false; if (uiDrop) uiFlushTimer.restart(); }
    onUiWantedChanged: syncUi()
    function syncUi() {
        if (uiWanted && !ui) {
            var u = uiComp.createObject(uiHost, { mp: mpRef });
            lyrSync = u.lyrSync; lyricSync = u.lyrSync; menuCol = u.menuCol; searchField = u.searchField;
            albumHero = u.albumHero; artistHero = u.artistHero; collectionHero = u.collectionHero;
            playlistHero = u.playlistHero; queueHero = u.queueHero; searchHero = u.searchHero;
            searchSongsHero = u.searchSongsHero; songsHero = u.songsHero; rootBg = u.rootBg;
            ui = u;
            Qt.callLater(mp.refocus);
        } else if (!uiWanted && ui) {
            var d = ui;
            ui = null;
            d.destroy();
            Qt.callLater(gc);
        }
    }
    Timer { id: uiKeep; interval: 6000 }
    Timer { id: uiFlushTimer; interval: 400; onTriggered: mp.uiFlushed = true }
    onFrameSwapped: if (uiDrop && !uiFlushed && !ui) Qt.callLater(function () { mp.uiFlushed = true; })
    Component { id: uiComp; MpLayout {} }
    Item { id: uiHost; anchors.fill: parent }

    RegularExpressionValidator { id: numRx; regularExpression: /^[0-9]{0,4}$/ }

}
