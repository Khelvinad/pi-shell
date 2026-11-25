import QtQuick
import Quickshell
import Quickshell.Io
import "../scenes/SceneCatalog.js" as SceneCatalog
import "wp-trans.js" as WpTrans

WpTransitionServices {
    property alias wpImportProcess: wpImportProcess
    property alias wpScriptSaver: wpScriptSaver
    property alias wpStillReader: wpStillReader

    Process {
        id: wpScriptSaver
        // bash, not python: saves ~40 ms of interpreter start on every switch
        command: ["bash", "-c", "mkdir -p \"$HOME/.cache/quickshell\" && cat > \"$HOME/.cache/quickshell/wp-apply.sh\""]
        running: false
        stdinEnabled: true
        property bool _busy: false
        property string _pending: ""

        onRunningChanged: {
            if (!running) {
                wpScriptSaver.stdinEnabled = true;
                if (wpRunner.running) {
                    wpRunner.running = false;
                    Qt.callLater(function() { wpRunner.running = true; });
                } else {
                    wpRunner.running = true;
                }
            }
        }

        function _doSave(script) {
            if (wpScriptSaver._busy) {
                wpScriptSaver._pending = script;
                return;
            }
            wpScriptSaver._busy = true;
            wpScriptSaver.running = true;
            wpScriptSaver.write(script);
            wpScriptSaver.stdinEnabled = false;
        }
    }

    Process {
        id: wpRunner
        command: ["bash", "-c", "bash \"$HOME/.cache/quickshell/wp-apply.sh\""]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                if (line !== "QS_COLORS_READY " + _revealAwaitPath) return;
                _revealAwaitPath = "";
                paletteReveal.colorsDone();
                colorExtraction.reload();
            }
        }
        onRunningChanged: {
            if (!running) {
                var cur = globalState.currentWallpaper;
                var lst = globalState.wallpaperList;
                if (lst.some(function (wp) { return wp.current !== (wp.path === cur); })) {
                    globalState.wallpaperList = lst.map(function (wp) {
                        return { path: wp.path, name: wp.name, current: wp.path === cur, animated: wp.animated, thumb: wp.thumb };
                    });
                }
                if (_revealAwaitPath !== "" && wpScriptSaver._pending === "") {
                    _revealAwaitPath = "";
                    paletteReveal.colorsDone();
                    colorExtraction.reload();
                }
                // The latest color script is done: its colors.json is final, stop guarding
                if (wpScriptSaver._pending === "") paletteReveal.guardColors = "";
                walColorReloadTimer.restart();
                walColorReload2Timer.restart();
                walColorReload3Timer.restart();
                wpStillReader.running = true;
                wpScriptSaver._busy = false;
                if (wpScriptSaver._pending !== "") {
                    var p = wpScriptSaver._pending;
                    wpScriptSaver._pending = "";
                    wpScriptSaver._doSave(p);
                }
            }
        }
    }

    Process {
        id: wpStillReader
        command: ["bash", "-c", "cat \"$HOME/.cache/wallpaper-selector/current-still.txt\" 2>/dev/null"]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                if (line !== "") globalState.currentWallpaperStill = line;
            }
        }
    }

    readonly property string wpImportScript:
      "MODE=\"$1\"; T=\"$2\"; shift 2\n" +
      "D=\"$HOME/Wallpapers\"; mkdir -p \"$D\"\n" +
      "PAT=\"\"; for e in jpg jpeg png webp mp4 webm mkv; do PAT=\"$PAT *.$e *.${e^^}\"; done; PAT=\"${PAT# }\"\n" +
      "if [ \"$MODE\" = pick ]; then\n" +
      "  echo PICKING\n" +
      "  NL=$'\\n'\n" +
      "  if command -v zenity >/dev/null 2>&1; then\n" +
      "    OUT=$(zenity --file-selection --multiple --separator=\"$NL\" --title=\"$T\" --filename=\"$HOME/\" --file-filter=\"$T | $PAT\" 2>/dev/null) || { echo CANCEL; exit 0; }\n" +
      "  elif command -v kdialog >/dev/null 2>&1; then\n" +
      "    OUT=$(kdialog --title \"$T\" --getopenfilename \"$HOME\" \"$PAT|$T\" --multiple --separate-output 2>/dev/null) || { echo CANCEL; exit 0; }\n" +
      "  elif command -v yad >/dev/null 2>&1; then\n" +
      "    OUT=$(yad --file --multiple --separator=\"$NL\" --title=\"$T\" --file-filter=\"$T | $PAT\" 2>/dev/null) || { echo CANCEL; exit 0; }\n" +
      "  else echo NOPICKER; exit 0; fi\n" +
      "  [ -n \"$OUT\" ] || { echo CANCEL; exit 0; }\n" +
      "  mapfile -t SEL <<< \"$OUT\"\n" +
      "  set -- \"${SEL[@]}\"\n" +
      "fi\n" +
      "echo COPYING\n" +
      "ADD=0; DUP=0; BAD=0\n" +
      "for f in \"$@\"; do\n" +
      "  [ -n \"$f\" ] || continue\n" +
      "  [ -f \"$f\" ] || { BAD=$((BAD+1)); continue; }\n" +
      "  case \"${f,,}\" in *.jpg|*.jpeg|*.png|*.webp|*.mp4|*.webm|*.mkv) ;; *) BAD=$((BAD+1)); continue ;; esac\n" +
      "  DST=\"$D/$(basename \"$f\")\"\n" +
      "  if [ -e \"$DST\" ]; then\n" +
      "    if cmp -s \"$f\" \"$DST\"; then DUP=$((DUP+1)); continue; fi\n" +
      "    B=\"${DST%.*}\"; X=\"${DST##*.}\"; i=2\n" +
      "    while [ -e \"$B-$i.$X\" ]; do i=$((i+1)); done\n" +
      "    DST=\"$B-$i.$X\"\n" +
      "  fi\n" +
      "  if cp -- \"$f\" \"$DST\"; then ADD=$((ADD+1)); else BAD=$((BAD+1)); fi\n" +
      "done\n" +
      "echo \"RESULT $ADD $DUP $BAD\"\n"

    property int wpImportExtraBad: 0

    Process {
        id: wpImportProcess
        running: false
        command: ["true"]
        stdout: SplitParser { onRead: (line) => handleWpImportLine(line) }
        onRunningChanged: {
            if (running) return;
            if (globalState.wpImportState === "picking" || globalState.wpImportState === "copying") globalState.wpImportState = "";
        }
    }

    Timer {
        id: wpImportCloseTimer
        interval: 1800; repeat: false
        onTriggered: if (globalState.wpImportState === "done" && !globalState.wpImportDragHover) globalState.wpImportOpen = false
    }

    function wpImportShow() {
        if (!wpImportProcess.running) { globalState.wpImportState = ""; globalState.wpImportMsg = ""; }
        wpImportCloseTimer.stop();
        globalState.wpImportOpen = true;
    }

    function wpImportStart(mode, paths, extraBad) {
        if (wpImportProcess.running) return;
        wpImportCloseTimer.stop();
        wpImportExtraBad = extraBad || 0;
        globalState.wpImportMsg = "";
        globalState.wpImportState = mode === "pick" ? "picking" : "copying";
        wpImportProcess.command = ["bash", "-c", wpImportScript, "qs-wpimport", mode, tr("wpi_title_add")].concat(paths || []);
        wpImportProcess.running = true;
    }

    function wpImportPick() { wpImportStart("pick", [], 0); }

    Process {
        id: wpDeleteProcess
        running: false
        command: ["true"]
        stdout: SplitParser {
            onRead: (line) => { if (line.trim().indexOf("ERR") === 0) console.warn("[wallpaper] couldn't delete:", line); }
        }
        onRunningChanged: if (!running) wallpaperDirReloadTimer.restart()
    }

    function wpDeleteFile(path) {
        globalState.wpDeleteConfirm = "";
        if (!path || path === globalState.currentWallpaper || wpDeleteProcess.running) return;
        globalState.wallpaperList = globalState.wallpaperList.filter(function(w) { return w.path !== path; });
        wpDeleteProcess.command = ["bash", "-c",
            "F=\"$1\"; N=$(basename \"$F\"); TD=\"$HOME/.cache/wallpaper-selector/thumbs\"; " +
            "[ -f \"$F\" ] || { echo \"ERR missing $F\"; exit 0; }; " +
            "if command -v gio >/dev/null 2>&1 && gio trash -- \"$F\" 2>/dev/null; then echo OK trash; " +
            "elif command -v trash-put >/dev/null 2>&1 && trash-put -- \"$F\" 2>/dev/null; then echo OK trash; " +
            "elif rm -f -- \"$F\"; then echo OK rm; else echo \"ERR rm $F\"; fi; " +
            "rm -f -- \"$TD/$N.png\" \"$TD/$N.thumb.jpg\"",
            "qs-wpdelete", path];
        wpDeleteProcess.running = true;
    }

    function wpImportHandleDrop(drop) {
        globalState.wpImportDragHover = false;
        globalState.wpImportOpen = true;
        var local = [], extra = 0;
        if (drop.hasUrls) {
            for (var i = 0; i < drop.urls.length; i++) {
                var u = drop.urls[i].toString();
                if (u.indexOf("file://") === 0) local.push(decodeURIComponent(u.substring(7)));
                else extra++;
            }
        }
        drop.accept(Qt.CopyAction);
        if (local.length === 0) {
            globalState.wpImportState = "done";
            globalState.wpImportMsgKind = "err";
            globalState.wpImportMsg = tr("wpi_nothing");
            return;
        }
        wpImportStart("copy", local, extra);
    }

    function handleWpImportLine(line) {
        var t = line.trim();
        if (t === "PICKING")      globalState.wpImportState = "picking";
        else if (t === "COPYING") globalState.wpImportState = "copying";
        else if (t === "CANCEL")  globalState.wpImportState = "";
        else if (t === "NOPICKER") {
            Quickshell.execDetached(["env", "-u", "GALLIUM_THREAD", "-u", "mesa_glthread", "-u", "MALLOC_CONF", "bash", "-c", "mkdir -p \"$HOME/Wallpapers\"; xdg-open \"$HOME/Wallpapers\""]);
            globalState.wpImportState = "done";
            globalState.wpImportMsgKind = "warn";
            globalState.wpImportMsg = tr("wpi_nopicker");
        } else if (t.indexOf("RESULT ") === 0) {
            var p = t.split(" ");
            var a = parseInt(p[1]) || 0, d = parseInt(p[2]) || 0, b = (parseInt(p[3]) || 0) + wpImportExtraBad;
            var parts = [];
            if (a > 0) parts.push(tr("wpi_added").replace("%1", a));
            if (d > 0) parts.push(tr("wpi_dup").replace("%1", d));
            if (b > 0) parts.push(tr("wpi_bad").replace("%1", b));
            if (parts.length === 0) parts.push(tr("wpi_nothing"));
            globalState.wpImportMsg = parts.join("  ·  ");
            globalState.wpImportMsgKind = a > 0 ? ((b > 0 || d > 0) ? "warn" : "ok") : "err";
            globalState.wpImportState = "done";
            if (a > 0) {
                wallpaperDirReloadTimer.restart();
                if (b === 0 && d === 0) wpImportCloseTimer.restart();
            }
        }
    }

    function buildMpvLaunchBashSnippet() {
      var fpsFilter = globalState.wallpaperFpsLimit < 60 ? ("fps=" + globalState.wallpaperFpsLimit) : "";
      return (
        "SOCK=\"$XDG_RUNTIME_DIR/mpvpaper-wallpaper.sock\"\n" +
        "rm -f \"$SOCK\" 2>/dev/null\n" +
        "SCREEN_W=$(hyprctl monitors -j 2>/dev/null | jq '[.[] | select(.disabled==false) | .width] | max // empty')\n" +
        "SCREEN_H=$(hyprctl monitors -j 2>/dev/null | jq '[.[] | select(.disabled==false) | .height] | max // empty')\n" +
        "[ -z \"$SCREEN_W\" ] && SCREEN_W=1920\n" +
        "[ -z \"$SCREEN_H\" ] && SCREEN_H=1080\n" +
        "MPVOPTS=\"no-audio loop-file=inf panscan=1.0 hwdec=auto-safe vd-lavc-threads=2 input-ipc-server=$SOCK\"\n" +
        "VF_PARTS=\"\"\n" +
        "if command -v ffprobe >/dev/null 2>&1; then\n" +
        "  read -r SRC_W SRC_H < <(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=s=x:p=0 \"$WALLPAPER\" 2>/dev/null | tr 'x' ' ')\n" +
        "  if [ -n \"$SRC_W\" ] && [ -n \"$SRC_H\" ]; then\n" +
        "    NEEDSCALE=0\n" +
        "    [ \"$SRC_W\" -gt \"$SCREEN_W\" ] 2>/dev/null && NEEDSCALE=1\n" +
        "    [ \"$SRC_H\" -gt \"$SCREEN_H\" ] 2>/dev/null && NEEDSCALE=1\n" +
        "    if [ \"$NEEDSCALE\" = \"1\" ]; then\n" +
        "      TGT_W=$SCREEN_W; TGT_H=$(( SRC_H * SCREEN_W / SRC_W ))\n" +
        "      if [ \"$TGT_H\" -gt \"$SCREEN_H\" ]; then TGT_H=$SCREEN_H; TGT_W=$(( SRC_W * SCREEN_H / SRC_H )); fi\n" +
        "      VF_PARTS=\"scale=${TGT_W}:${TGT_H}\"\n" +
        "    fi\n" +
        "  fi\n" +
        "fi\n" +
        (fpsFilter !== "" ? ("VF_PARTS=\"${VF_PARTS:+$VF_PARTS,}" + fpsFilter + "\"\n") : "") +
        "[ -n \"$VF_PARTS\" ] && MPVOPTS=\"$MPVOPTS vf=$VF_PARTS\"\n" +
        "setsid env -u GALLIUM_THREAD -u mesa_glthread -u MALLOC_CONF mpvpaper -o \"$MPVOPTS\" '*' \"$WALLPAPER\" >/dev/null 2>&1 &\n" +
        "disown\n"
      );
    }

    function setWallpaperWatchingPaused(paused) {
      if (!isCurrentWallpaperAnimated()) return;
      var val = paused ? "true" : "false";
      var script =
        "SOCK=\"$XDG_RUNTIME_DIR/mpvpaper-wallpaper.sock\"\n" +
        "[ -S \"$SOCK\" ] && echo '{\"command\":[\"set_property\",\"pause\"," + val + "]}' | socat - \"$SOCK\" >/dev/null 2>&1\n";
      Quickshell.execDetached(["bash", "-c", script]);
    }

    function isCurrentWallpaperAnimated() {
      var cur = globalState.currentWallpaper;
      if (cur === "") return false;
      var ext = cur.split(".").pop().toLowerCase();
      return ext === "mp4" || ext === "webm" || ext === "mkv";
    }

    function setWallpaperFpsLimit(v) {
      v = Math.max(10, Math.min(60, Math.round(v)));
      globalState.wallpaperFpsLimit = v;
      savePrefs();
      if (!isCurrentWallpaperAnimated()) return;
      var fpsFilter = v < 60 ? ("fps=" + v) : "";
      var script =
        "SOCK=\"$XDG_RUNTIME_DIR/mpvpaper-wallpaper.sock\"\n" +
        "[ -S \"$SOCK\" ] && echo '{\"command\":[\"vf\",\"set\"," + JSON.stringify(fpsFilter) + "]}' | socat - \"$SOCK\" >/dev/null 2>&1\n";
      Quickshell.execDetached(["bash", "-c", script]);
    }

    function updateWallpaperPauseState() {
      setWallpaperWatchingPaused(globalState.lockScreenActive || globalState.wpFullscreenActive);
    }

    function isVideoPath(path) {
        var ext = path.split(".").pop().toLowerCase();
        return ext === "mp4" || ext === "webm" || ext === "mkv";
    }

    function applyWallpaper(path) {
        var job = wallpaperTransitionJob(path);
        if (job) { parallaxLayer.wpTrans.start(job); return; }
        var plan = _revealPlan(path);
        if (plan) _revealWallpaper(path, plan);
        else applyWallpaperNow(path, false);
    }

    // Palette reveal: the color script runs first, then the shell launches awww; this is the awaited wallpaper
    property string _revealAwaitPath: ""
    function _revealPlan(path) {
        if (!globalState.wpRevealUi) return null;
        // With a preset palette applied to the shell, the wallpaper doesn't change the UI colors
        if (globalState.paletteSource === "preset" && globalState.presetApplyQuickshell) return null;
        if (path === globalState.currentWallpaper) return null;
        var c = wpTransConfig();
        if (c.type === "none") return null;
        // Resolve random/alias types here and pass the concrete result to awww: both draw the same front
        return { c: c, r: wpTransResolve(c) };
    }
    function _revealWallpaper(path, plan) {
        var video = isVideoPath(path);
        paletteReveal.prepare(plan.r, plan.c, applyMatugenColors, function (started) {
            _runRevealVisual(_revealVisualBash(path, video, plan), started, null);
        });
        _revealAwaitPath = path;
        _revealReadCachedColors(path);
        applyWallpaperNow(path, true)();
    }
    // Known wallpaper: hand its cached palette to the reveal at once; a stale cache prints nothing
    function _revealReadCachedColors(path) {
        if (revealCacheProc.running) revealCacheProc.running = false;
        revealCacheProc.forPath = path;
        revealCacheProc.command = ["bash", "-c",
            "CC=\"$HOME/.cache/wallpaper-selector/colors/$2.json\"; [ -s \"$CC\" ] && [ \"$CC\" -nt \"$1\" ] && cat \"$CC\"",
            "qs-reveal-cache", path, Qt.md5(path)];
        Qt.callLater(function () { revealCacheProc.running = true; });
    }
    Process {
        id: revealCacheProc
        property string forPath: ""
        stdout: StdioCollector {
            onStreamFinished: {
                var raw = this.text.trim();
                // A newer switch replaced this one: its answer belongs to an old wallpaper
                if (!raw || revealCacheProc.forPath !== _revealAwaitPath) return;
                try {
                    var colors = JSON.parse(raw).colors;
                    if (colors) paletteReveal.provideColors(colors);
                } catch (e) {}
            }
        }
    }

    // Prewarm per-wallpaper colors and a screen-sized BMP at idle priority, so switches never wait
    function wpPrewarm() {
        var list = globalState.wallpaperList || [];
        if (list.length === 0 || wpPrewarmProc.running) return;
        var paths = list.map(function (w) { return w.path; });
        wpPrewarmProc.command = ["bash", "-c", _wpPrewarmBash(), "qs-wp-prewarm"].concat(paths);
        wpPrewarmProc.running = true;
    }
    function _wpPrewarmBash() {
        return sceneSeedsBash +
            "exec setpriv --pdeathsig TERM nice -n 19 ionice -c3 bash -s -- \"$@\" <<'QSPREWARM'\n" +
            "CACHEDIR=\"$HOME/.cache/wallpaper-selector\"\n" +
            "mkdir -p \"$CACHEDIR/colors\" \"$CACHEDIR/scaled\"\n" +
            _wpScreenBash() +
            "for WALLPAPER in \"$@\"; do\n" +
            "  [ -f \"$WALLPAPER\" ] || continue\n" +
            "  NAME=$(basename \"$WALLPAPER\")\n" +
            "  case \"${WALLPAPER,,}\" in *.mp4|*.webm|*.mkv)\n" +
            "    SRC=\"$CACHEDIR/frame-$NAME.png\"\n" +
            "    [ -s \"$SRC\" ] || ffmpeg -nostdin -y -loglevel error -ss 0 -i \"$WALLPAPER\" -frames:v 1 \"$SRC\" 2>/dev/null\n" +
            "    [ -s \"$SRC\" ] || continue ;;\n" +
            "  *) SRC=\"$WALLPAPER\" ;;\n" +
            "  esac\n" +
            _wpCacheBash("  ") +
            "  if ! { [ -s \"$CC\" ] && [ \"$CC\" -nt \"$WALLPAPER\" ]; }; then\n" +
            "    T=\"$CC.tmp\"\n" +
            "    { " + matugenSrc + " \"$SRC\" --dry-run --source-color-index 1 --type scheme-fidelity --fallback-color '#888888' -j hex 2>/dev/null || " +
            matugenSrc + " \"$SRC\" --dry-run --source-color-index 0 --type scheme-fidelity --fallback-color '#888888' -j hex 2>/dev/null; } > \"$T\"\n" +
            "    if [ -s \"$T\" ]; then mv \"$T\" \"$CC\"; else rm -f \"$T\"; fi\n" +
            "  fi\n" +
            "  SC=\"$CACHEDIR/scaled/${KEY}_${SW}x${SH}.bmp\"\n" +
            "  if ! { [ -s \"$SC\" ] && [ \"$SC\" -nt \"$SRC\" ]; }; then\n" +
            "    DIM=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=s=x:p=0 \"$SRC\" 2>/dev/null)\n" +
            "    if [ -n \"$DIM\" ] && [ \"$DIM\" != \"${SW}x${SH}\" ]; then\n" +
            "      ffmpeg -nostdin -y -loglevel error -i \"$SRC\" -vf \"scale=$SW:$SH:force_original_aspect_ratio=increase:flags=lanczos,crop=$SW:$SH\" -frames:v 1 \"$SC.tmp.bmp\" 2>/dev/null && mv \"$SC.tmp.bmp\" \"$SC\"\n" +
            "    fi\n" +
            "  fi\n" +
            "done\n" +
            "QSPREWARM\n";
    }
    Process { id: wpPrewarmProc }
    // Waits after the wallpaper list (re)loads so the prewarm never competes with shell startup
    Timer { id: wpPrewarmTimer; interval: 20000; onTriggered: wpPrewarm() }
    Connections {
        target: globalState
        function onWallpaperListChanged() { wpPrewarmTimer.restart(); }
    }
    // awww with the resolved flags; prints QS_REVEAL_GO <fps> as soon as awww accepted the image
    function _revealVisualBash(path, video, plan) {
        var flags = WpTrans.resolvedArgs(plan.r, plan.c, "$FPS");
        return "WALLPAPER=" + JSON.stringify(path) + "\n" +
            "NAME=$(basename \"$WALLPAPER\")\n" +
            "CACHEDIR=\"$HOME/.cache/wallpaper-selector\"\n" +
            _wpScreenBash() +
            (video ? "IMG=\"$CACHEDIR/frame-$NAME.png\"\n[ -f \"$IMG\" ] || IMG=\"$WALLPAPER\"\n" : "IMG=\"$WALLPAPER\"\n") +
            // Pre-scaled to the screen (wpPrewarm): awww skips decoding and resizing a 4K image
            _wpCacheBash("") +
            "SC=\"$CACHEDIR/scaled/${KEY}_${SW}x${SH}.bmp\"\n" +
            "[ -s \"$SC\" ] && [ \"$SC\" -nt \"$IMG\" ] && IMG=\"$SC\"\n" +
            // Rapid switches: a previous video may have started playing since; freeze it here
            _wpFreezeVideoBash() +
            "awww img \"$IMG\" " + flags + "\n" +
            "echo \"QS_REVEAL_GO $FPS\"\n" +
            (video ? "sleep " + WpTrans.sleepExpr(plan.c, "$FPS") + "\n" + buildMpvLaunchBashSnippet() +
                     "notify-send Wallpaper \"$NAME (animado)\"\n"
                   : "notify-send Wallpaper \"$NAME\"\n");
    }
    // Quickshell reports the stopped process's exit after new callbacks are set: it must not call `done`
    function _runRevealVisual(script, started, done) {
        if (revealVisualProc.running) { revealVisualProc.killPending = true; revealVisualProc.running = false; }
        revealVisualProc.started = started;
        revealVisualProc.done = done;
        revealVisualProc.command = ["bash", "-c", script];
        Qt.callLater(function () { revealVisualProc.running = true; });
    }
    Process {
        id: revealVisualProc
        property var started: null
        property var done: null
        property bool killPending: false
        onExited: {
            if (killPending) { killPending = false; return; }
            if (!done) return;
            var d = done; done = null; d();
        }
        stdout: SplitParser {
            onRead: (line) => {
                var m = line.match(/^QS_REVEAL_GO (\d+)/);
                if (!m || !revealVisualProc.started) return;
                var cb = revealVisualProc.started;
                revealVisualProc.started = null;
                var c = wpTransConfig();
                cb(c.fps > 0 ? c.fps : parseInt(m[1]));
            }
        }
    }

    function wallpaperTransitionJob(path) {
        var scene = SceneCatalog.idFromPath(path) !== "", video = isVideoPath(path);
        var newShown = scene || (globalState.parallaxEnabled && !video);
        // While a scene transition runs, every switch goes through it so it can stack
        if (path === globalState.currentWallpaper || !(newShown || (parallaxLayer.visible && parallaxLayer.liveShown) || parallaxLayer.wpTrans.busy)) return null;
        var plan = _revealPlan(path);
        return {
            scene: scene, newShown: newShown, baseline: path,
            sceneSwap: scene && parallaxLayer.sceneId !== "",
            reveal: plan !== null,
            apply: function () { return applyWallpaperNow(path, true); },
            visual: function (to) { return _wpTransitionBash(path, to, video, null); },
            // Palette reveal: hold the new palette now (colors run early), wipe later via revealStart
            revealPrepare: function () {
                paletteReveal.prepare(plan.r, plan.c, applyMatugenColors, null, true);
                _revealAwaitPath = path;
                _revealReadCachedColors(path);
            },
            revealStart: function (to, done) {
                paletteReveal.setLaunch(function (started) {
                    _runRevealVisual(_wpTransitionBash(path, to, video, plan), started, done);
                });
                paletteReveal.trigger();
            }
        };
    }

    // Freezes the live (mpvpaper) wallpaper and hands that exact frame (ffmpeg, GPU-scaled) to awww under a lock
    function _wpFreezeBodyBash() {
        return "SOCK=\"$XDG_RUNTIME_DIR/mpvpaper-wallpaper.sock\"\n" +
            "LAST=\"$XDG_RUNTIME_DIR/qs-wp-last.bmp\"\n" +
            "if pgrep -x mpvpaper >/dev/null 2>&1 && [ -S \"$SOCK\" ]; then\n" +
            // A later script of the same switch must not freeze the video this switch just started
            "  CURV=$(printf '%s\\n' '{\"command\":[\"get_property\",\"path\"]}' | socat -t 1 - UNIX-CONNECT:\"$SOCK\" 2>/dev/null | jq -r '.data // empty' 2>/dev/null)\n" +
            "  [ -n \"$CURV\" ] && [ \"$CURV\" = \"$WALLPAPER\" ] && exit 0\n" +
            "  R=$(printf '%s\\n' '{\"command\":[\"set_property\",\"pause\",true]}' '{\"command\":[\"get_property\",\"time-pos\"]}' '{\"command\":[\"get_property\",\"path\"]}' | socat -t 1 - UNIX-CONNECT:\"$SOCK\" 2>/dev/null)\n" +
            "  POS=$(printf '%s\\n' \"$R\" | jq -r 'select((.data|type)==\"number\") | .data' 2>/dev/null | head -1)\n" +
            "  VP=$(printf '%s\\n' \"$R\" | jq -r 'select((.data|type)==\"string\") | .data' 2>/dev/null | head -1)\n" +
            "  rm -f \"$LAST\"\n" +
            "  if [ -n \"$POS\" ] && [ -f \"$VP\" ]; then\n" +
            _wpScreenBash().replace(/^/gm, "    ").replace(/    $/, "") +
            "    ffmpeg -nostdin -y -loglevel error -hwaccel vaapi -hwaccel_device /dev/dri/renderD128 -hwaccel_output_format vaapi -ss \"$POS\" -i \"$VP\" -vf \"scale_vaapi=w=$SW:h=$SH:force_original_aspect_ratio=increase:mode=hq,hwdownload,format=nv12\" -frames:v 1 \"$LAST\" 2>/dev/null\n" +
            "    [ -s \"$LAST\" ] || ffmpeg -nostdin -y -loglevel error -ss \"$POS\" -i \"$VP\" -vf \"scale=$SW:$SH:force_original_aspect_ratio=increase:flags=lanczos\" -frames:v 1 \"$LAST\" 2>/dev/null\n" +
            "    if [ -s \"$LAST\" ]; then awww img \"$LAST\" -t none; sleep 0.05; fi\n" +
            "  fi\n" +
            "fi\n" +
            "pkill -x mpvpaper 2>/dev/null\n";
    }
    // Foreground freeze (waits for one already running)
    function _wpFreezeVideoBash() {
        return "(\nflock 9\n" + _wpFreezeBodyBash() + ") 9>\"$XDG_RUNTIME_DIR/qs-wp-freeze.lock\"\n";
    }
    // Background freeze: the lock is taken before forking and held by the child
    function _wpFreezeVideoBgBash() {
        return "exec 9>\"$XDG_RUNTIME_DIR/qs-wp-freeze.lock\"\nflock 9\n(\n" + _wpFreezeBodyBash() + ") &\nexec 9>&-\n";
    }
    function _wpFreezeWaitBash() {
        return "flock \"$XDG_RUNTIME_DIR/qs-wp-freeze.lock\" true\n";
    }

    // plan: palette reveal plan (resolved flags + start marker) or null
    function _wpTransitionBash(path, to, video, plan) {
        return "#!/bin/bash\n" +
            "WALLPAPER=" + JSON.stringify(path) + "\n" +
            "TO=" + JSON.stringify(to) + "\n" +
            "NAME=$(basename \"$WALLPAPER\")\n" +
            "CACHEDIR=\"$HOME/.cache/wallpaper-selector\"\n" +
            _wpFreezeVideoBash() +
            "FPS=$(hyprctl monitors -j 2>/dev/null | jq '[.[] | .refreshRate] | max | floor' 2>/dev/null)\n" +
            "[ \"$FPS\" -gt 0 ] 2>/dev/null || FPS=60\n" +
            (video ? "STILL=\"$CACHEDIR/frame-$NAME.png\"\n" +
                "for i in $(seq 40); do [ \"$(cat \"$CACHEDIR/current-still.txt\" 2>/dev/null)\" = \"$STILL\" ] && break; sleep 0.1; done\n" +
                "[ -n \"$TO\" ] || TO=\"$STILL\"\n"
                : "[ -n \"$TO\" ] || TO=\"$WALLPAPER\"\n" +
                  // plain image: the screen-sized copy from wpPrewarm spares awww decoding/resizing it
                  "if [ \"$TO\" = \"$WALLPAPER\" ]; then " + _wpCacheBash("").replace(/\n/g, "; ") +
                  "read -r _F SW SH < <(hyprctl monitors -j 2>/dev/null | jq -r '[.[] | select(.disabled==false)] | \"0 \\(map(.width) | max) \\(map(.height) | max)\"' 2>/dev/null); " +
                  "SC=\"$CACHEDIR/scaled/${KEY}_${SW}x${SH}.bmp\"; [ -s \"$SC\" ] && [ \"$SC\" -nt \"$WALLPAPER\" ] && TO=\"$SC\"; fi\n") +
            "awww img \"$TO\" " + (plan ? WpTrans.resolvedArgs(plan.r, plan.c, "$FPS") : wpTransFlags("$FPS")) + "\n" +
            (plan ? "echo \"QS_REVEAL_GO $FPS\"\n" : "") +
            "sleep " + wpTransSleep("$FPS") + "\n" +
            (video ? buildMpvLaunchBashSnippet() + "notify-send Wallpaper \"$NAME (animado)\"\n" : "notify-send Wallpaper \"$NAME\"\n");
    }

    function applyWallpaperNow(path, skipVisual) {
        if (profileStore.editing !== "" && profileStore.editing !== path) profileStore.editing = "";
        switchProfileForWallpaper(path);
        globalState.currentWallpaper = path;
        var mode = globalState.colorMode === "light" ? "light" : "dark";
        var ext = path.split(".").pop().toLowerCase();
        var isVideo = (ext === "mp4" || ext === "webm" || ext === "mkv");
        var presetForKitty = globalState.paletteSource === "preset" && globalState.presetApplyKitty;
        var presetForQuickshell = globalState.paletteSource === "preset" && globalState.presetApplyQuickshell;
        var script = _wpHeaderBash(path, mode, isVideo) +
            "(\n" + _wpColorBash(presetForKitty, presetForQuickshell) + ") &\n" +
            "COLORPID=$!\n" + (skipVisual ? "" : _wpVisualBash()) +
            "wait \"$COLORPID\" 2>/dev/null\n" +
            "echo \"$NAME\" > \"$CACHEDIR/current.txt\"\n" +
            buildAccentSyncSnippet();
        if (skipVisual) return function () { wpScriptSaver._doSave(script); };
        wpScriptSaver._doSave(script);
    }

    function _wpHeaderBash(path, mode, isVideo) {
        return "#!/bin/bash\n" + sceneSeedsBash +
            "WALLPAPER=" + JSON.stringify(path) + "\n" +
            "MODE=" + JSON.stringify(mode) + "\n" +
            "ANIMATED=" + (isVideo ? "1" : "0") + "\n" +
            "NAME=$(basename \"$WALLPAPER\")\n" +
            "CACHEDIR=\"$HOME/.cache/wallpaper-selector\"\n" +
            "mkdir -p \"$CACHEDIR\"\n" +
            _wpFreezeVideoBgBash() +
            "if [ \"$ANIMATED\" = \"1\" ]; then\n" +
            "  COLORSRC=\"$CACHEDIR/frame-$NAME.png\"\n" +
            "  if [ ! -f \"$COLORSRC\" ] && command -v ffmpeg >/dev/null 2>&1; then\n" +
            "    ffmpeg -nostdin -y -loglevel error -ss 0 -i \"$WALLPAPER\" -frames:v 1 \"$COLORSRC\" 2>/dev/null\n" +
            "  fi\n" +
            "  [ -f \"$COLORSRC\" ] || COLORSRC=\"$WALLPAPER\"\n" +
            "  STILL=\"$COLORSRC\"\n" +
            "else\n" +
            "  COLORSRC=\"$WALLPAPER\"\n" +
            "  STILL=\"$WALLPAPER\"\n" +
            "fi\n" +
            "echo -n \"$STILL\" > \"$CACHEDIR/current-still.txt\"\n";
    }

    // Shell colors first (QS_COLORS_READY), wal alongside without terminal writes; colors.json follows the wallpaper
    function _wpColorBash(presetForKitty, presetForQuickshell) {
        return "  WALPID=\"\"\n" +
            "  if command -v wal >/dev/null 2>&1; then wal -i \"$COLORSRC\" -n -q -s -t -e & WALPID=$!; fi\n" +
            _wpMatugenJsonBash() +
            (presetForQuickshell ? "" : "  echo \"QS_COLORS_READY $WALLPAPER\"\n") +
            "  [ -n \"$WALPID\" ] && wait \"$WALPID\"\n" +
            (presetForKitty ? _wpPresetKittyBash() : _wpTermBash());
    }
    // colors.json from the per-wallpaper cache when fresh, else matugen; replaced atomically only when changed
    function _wpMatugenJsonBash() {
        return "  COL_JSON=\"$HOME/.config/matugen/colors.json\"\n" +
            _wpCacheBash("  ") +
            "  mkdir -p \"$CACHEDIR/colors\" \"$HOME/.config/matugen\"\n" +
            "  CT=\"$CACHEDIR/colors/.cur.$$.json\"\n" +
            "  if [ -s \"$CC\" ] && [ \"$CC\" -nt \"$WALLPAPER\" ]; then cp \"$CC\" \"$CT\"; else\n" +
            "  { " + matugenSrc + " \"$COLORSRC\" --dry-run --source-color-index 1 --type scheme-fidelity --fallback-color '#888888' -j hex 2>/dev/null || " +
            matugenSrc + " \"$COLORSRC\" --dry-run --source-color-index 0 --type scheme-fidelity --fallback-color '#888888' -j hex; } > \"$CT\"\n" +
            "  [ -s \"$CT\" ] && cp \"$CT\" \"$CC\"\n" +
            "  fi\n" +
            "  if [ -s \"$CT\" ] && ! cmp -s \"$CT\" \"$COL_JSON\"; then mv -f \"$CT\" \"$COL_JSON\"; else rm -f \"$CT\"; fi\n";
    }
    // Cache paths of $WALLPAPER: CC = matugen colors JSON, KEY = md5 of the path (same as Qt.md5)
    function _wpCacheBash(ind) {
        return ind + "KEY=$(printf '%s' \"$WALLPAPER\" | md5sum | cut -c1-32)\n" +
               ind + "CC=\"$CACHEDIR/colors/$KEY.json\"\n";
    }
    // Screen size + refresh in one hyprctl call: FPS, SW, SH
    function _wpScreenBash() {
        return "read -r FPS SW SH < <(hyprctl monitors -j 2>/dev/null | jq -r '[.[] | select(.disabled==false)] | \"\\(map(.refreshRate) | max | floor) \\(map(.width) | max) \\(map(.height) | max)\"' 2>/dev/null)\n" +
            "[ \"$FPS\" -gt 0 ] 2>/dev/null || FPS=60\n" +
            "[ \"$SW\" -gt 0 ] 2>/dev/null || SW=1920\n" +
            "[ \"$SH\" -gt 0 ] 2>/dev/null || SH=1080\n";
    }
    function _wpTermBash() {
        return "  rm -f \"$HOME/.cache/wal/matugen-term.json\"\n" + buildPywalTermSnippet();
    }

    function _wpPresetKittyBash() {
        return "  cat > \"$HOME/.cache/wal/colors-kitty.conf\" << 'IRIDUM_KITTY_EOF'\n" +
            buildPresetKittyConf() +
            "IRIDUM_KITTY_EOF\n" +
            "  cat > \"$HOME/.cache/wal/sequences\" << 'IRIDUM_SEQ_EOF'\n" +
            buildPresetSequences() +
            "IRIDUM_SEQ_EOF\n" +
            kittyReloadBash;
    }

    function _wpVisualBash() {
        var flags = wpTransFlags("$FPS");   // once: only one of the two branches runs
        return "(\n" + _wpFreezeWaitBash() +
            "FPS=$(hyprctl monitors -j 2>/dev/null | jq '[.[] | .refreshRate] | max | floor' 2>/dev/null)\n" +
            "[ \"$FPS\" -gt 0 ] 2>/dev/null || FPS=60\n" +
            "if [ \"$ANIMATED\" = \"1\" ]; then\n" +
            "  awww img \"$COLORSRC\" " + flags + "\n" +
            "  sleep " + wpTransSleep("$FPS") + "\n" +
        buildMpvLaunchBashSnippet() +
            "else\n" +
            "  awww img \"$WALLPAPER\" " + flags + "\n" +
            "fi\n" +
            "if [ \"$ANIMATED\" = \"1\" ]; then notify-send Wallpaper \"$NAME (animado)\"; else notify-send Wallpaper \"$NAME\"; fi\n" +
            ") &\n" +
            "disown\n";
    }
}
