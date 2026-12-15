import QtQuick

WindowsState {
    property string clipKind:         ""
    property string clipText:         ""
    property string clipImagePath:    ""
    property string clipImageMime:    ""
    property int    clipImageBytes:   0
    property var    clipFiles:        []
    property string clipSig:          ""
    property string clipDismissedSig: ""
    property bool   clipBulgeOpen:    false
    property bool   clipAutoOpened:   false
    property bool   clipEditing:      false
    property bool   clipDragHover:    false
    property bool   clipDraggingOut:  false
    property bool   clipOpenOnNext:   false
    property bool   clipPinned:       true
    property bool   clipClearing:     false
    readonly property bool clipHasContent: clipKind === "text" || clipKind === "image" || clipKind === "files"

    function clipBulgeBusy() {
        return powerMenuOpen || windowPreviewOpen || notchMediaOpen || notchSearchOpen || islandSearchOpen ||
               wsPreviewOpen || netBulgeOpen || islandControlOpen || notchControlOpen ||
               privBulgeOpen || battBulgeOpen || weatherBulgeOpen || monBulgeOpen || clockBulgeOpen || desktopEditMode || lockScreenActive;
    }

    function openClipBulge(auto) {
        // Standalone clipboard panel: no bar module needed; opened by keybind/IPC.
        if (lockScreenActive) return;
        if (!clipHasContent && (auto || clipHistory.length === 0)) return;
        if (auto && clipBulgeBusy()) return;
        if (!auto) closeOthers("clip");
        clipAutoOpened = auto;
        clipBulgeOpen = true;
    }

    property bool   dndEnabled:      false
    property bool   notifClearing:      false
    property var    notifClearSnapshot: []
    property var    notifExpanded:      ({})

    function dismissNotifications(list) {
        var v = (list || []).slice();
        for (var i = 0; i < v.length; i++) {
            try { if (v[i]) v[i].dismiss(); }
            catch (e) { console.warn("[notifs] couldn't dismiss a notification:", e); }
        }
    }

    function clearAllNotifications() {
        if (notifClearing) return;
        var v = notificationsBackend.trackedNotifications.values.slice();
        if (v.length === 0) return;
        playUiSound("5");
        notifClearSnapshot = v;
        notifClearing = true;
        notifClearTimer.restart();
    }

    function toggleNotifGroup(key) {
        var m = Object.assign({}, notifExpanded);
        m[key] = !m[key];
        notifExpanded = m;
    }

    function groupNotifications(vals) {
        var groups = [], byKey = Object.create(null);
        for (var i = 0; i < vals.length; i++) {
            var n = vals[i];
            if (!n) continue;
            var name = n.appName || n.desktopEntry || "";
            var key = (name || "?").toLowerCase();
            var g = byKey[key];
            if (!g) { g = { key: key, appName: name, items: [] }; byKey[key] = g; groups.push(g); }
            g.items.push(n);
        }
        return groups;
    }

    property string notificationSoundPath:   ""
    property var    notificationSoundList:   []
    property bool   notificationSoundLoaded: false
    property real   notificationSoundVolume: 100
    property bool   notificationSoundExpanded: false
    // text-only clipboard history, newest first: [{ t: text, ts: ms }] (images/files are never kept)
    property var    clipHistory:    []
    property int    clipHistoryLimit: 25
    property string mediaTitle:    ""
    property string mediaArtist:   ""
    property string mediaArtUrl:   ""
    property string mediaArtColor: ""
    property string mediaStatus:   "Stopped"
    property real   mediaPosition: 0.0
    property int    mediaPosSeconds: 0
    property int    mediaDurSeconds: 0
    property var    mediaLyrics:        []
    property bool   mediaLyricsSynced:  false
    property string mediaLyricsSource:  ""
    property bool   mediaLyricsLoading: false
    property int    mediaLyricIndex:    -1
    property real   mediaLyricProgress: 0
    property string musicBarView:       "eq"
    property bool   lyricsOnlineFallback: true
    property bool   musicFsCavaEnabled:   false
    property real   musicFsCavaHeight:    0.33
    property real   musicFsCavaIntensity: 1.0
    property int    musicFsCavaWaves:     3
    property int    musicFsCavaFps:       40
    property string musicLyricsTrMode:    "off"
    property string musicLyricsTrLang:    ""
    property string musicLyricsTrEngine:  "auto"
    property bool   musicLyricsTrContext: true
    readonly property string musicLyricsTrTarget: musicLyricsTrLang !== "" ? musicLyricsTrLang : language
    property var    mediaLyricsTr:        []
    property var    musicLyricsTr:        []
    property string musicLyricsTrStatus:  ""
    function lyricsTrStatusOf(ok, err) {
        if (ok) return "ok";
        var e = String(err || "");
        if (e.indexOf("deep_translator") >= 0) return "missing";
        var g = e.indexOf("google:TooManyRequests") >= 0, q = e.indexOf("mymemory:QuotaExceeded") >= 0;
        return g && q ? "both" : q ? "quota" : g ? "google" : "error";
    }
    readonly property bool mediaHasLyrics: mediaLyrics.length > 0

    function lyricTrAt(i) {
        if (musicLyricsTrMode === "off") return "";
        var t = mediaLyricsTr[i], L = mediaLyrics;
        if (!t || i < 0 || i >= L.length) return "";
        return t.toLowerCase() === String(L[i].s).toLowerCase() ? "" : t;
    }
    function lyricShown(i) {
        var L = mediaLyrics;
        if (i < 0 || i >= L.length) return "";
        if ((musicLyricsTrMode === "replace" || musicLyricsTrMode === "inv") && L[i].s !== "") { var t = mediaLyricsTr[i]; if (t) return t; }
        return L[i].s;
    }
    // "sub": translation under the original; "inv": translation on top, original under it
    function lyricSubAt(i) {
        if (musicLyricsTrMode === "sub") return lyricTrAt(i);
        if (musicLyricsTrMode !== "inv" || lyricTrAt(i) === "") return "";
        return String(mediaLyrics[i].s);
    }
    function lyricSubNow() {
        if (!mediaLyricsSynced) return "";
        return lyricSubAt(mediaLyricIndex);
    }

    function lyricNow() {
        if (!mediaLyricsSynced || mediaLyricIndex < 0 || mediaLyricIndex >= mediaLyrics.length) return "";
        var t = lyricShown(mediaLyricIndex);
        return t !== "" ? t : "♪";
    }

    function lyricAt(off) {
        var L = mediaLyrics, i = (mediaLyricsSynced ? mediaLyricIndex : 0) + off;
        if (!mediaLyricsSynced && mediaLyricIndex < 0 && off < 0) return "";
        return i >= 0 && i < L.length ? lyricShown(i) : "";
    }

    property var    cavaBars: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
    property real   wavePhase: 0
}
