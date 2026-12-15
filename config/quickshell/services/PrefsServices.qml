import QtQuick
import Quickshell
import Quickshell.Io
import "prefs-rules.js" as PrefsRules
import "wp-trans.js" as WpTrans
import "../state/AlloyRules.js" as AlloyRules

// prefs.json load/save and rule-based validation
DesktopSettingsServices {
    Process {
        id: prefsLoader
        command: ["bash", "-c",
        "f=\"$HOME/.config/quickshell/prefs.json\"; [ -f \"$f\" ] || exit 0; cat \"$f\""
        ]
        running: true
        property string _buf: ""
        stdout: SplitParser { onRead: (line) => { prefsLoader._buf += line; } }
        onRunningChanged: {
            if (!running) {
                var raw = prefsLoader._buf.trim();
                prefsLoader._buf = "";
                profileLoader.running = true;
                Qt.callLater(syncCanvasInvertFile);
                Qt.callLater(function () { globalState.prefsLoaded = true; });
                if (!raw) { fitDefaultWidgetsToScreen(); return; }
                try {
                    var pd = JSON.parse(raw);
                    applyPrefsData(pd);
                    globalState.alloySnapPreview = pd.alloySnapPreview === true;
                    globalState.alloyZoneDrop = pd.alloyZoneDrop === true;
                    globalState.alloyArchiveEnabled = pd.alloyArchiveEnabled === true;
                    globalState.alloyPrivacyHistoryEnabled = pd.alloyPrivacyHistoryEnabled === true;
                    globalState.alloyClipboardExpiryHours = [0, 1, 24, 168].indexOf(pd.alloyClipboardExpiryHours) >= 0 ? pd.alloyClipboardExpiryHours : 0;
                    if (typeof pd.alloyGlassEnabled === "boolean") globalState.alloyGlassEnabled = pd.alloyGlassEnabled;
                    if (typeof pd.alloyGlassOpacity === "number" && isFinite(pd.alloyGlassOpacity)) globalState.alloyGlassOpacity = Math.max(0.55, Math.min(1, pd.alloyGlassOpacity));
                    if (typeof pd.alloyOutlineStrength === "number" && isFinite(pd.alloyOutlineStrength)) globalState.alloyOutlineStrength = Math.max(0.15, Math.min(1, pd.alloyOutlineStrength));
                    if (typeof pd.alloyWidgetOutlines === "boolean") globalState.alloyWidgetOutlines = pd.alloyWidgetOutlines;
                    globalState.alloyNote = typeof pd.alloyNote === "string" ? pd.alloyNote.slice(0, 16000) : "";
                    globalState.alloyRules = AlloyRules.sanitize(pd.alloyRules);
                    globalState.alloyRulesPaused = pd.alloyRulesPaused === true;
                    globalState.alloyQuietRecording = pd.alloyQuietRecording === true;
                    globalState.alloyQuietGaming = pd.alloyQuietGaming === true;
                    globalState.alloyQuietLowBattery = pd.alloyQuietLowBattery === true;
                    globalState.alloyQuietOnBattery = pd.alloyQuietOnBattery === true;
                    if (Array.isArray(pd.alloyActivities)) globalState.alloyActivities = pd.alloyActivities.filter(function(a) {
                        return a && typeof a.name === "string" && a.name.trim() && typeof a.wallpaper === "string";
                    }).slice(0, 20).map(function(a) {
                        var result = { name: a.name.slice(0, 48), wallpaper: a.wallpaper, quiet: a.quiet === true };
                        if (a.rules && typeof a.rules === "object") result.rules = {
                            recording: a.rules.recording === true, gaming: a.rules.gaming === true,
                            lowBattery: a.rules.lowBattery === true, onBattery: a.rules.onBattery === true
                        };
                        if (Array.isArray(a.customRules)) result.customRules = AlloyRules.sanitize(a.customRules);
                        if (typeof a.rulesPaused === "boolean") result.rulesPaused = a.rulesPaused;
                        if (a.widgets && typeof a.widgets === "object" && !Array.isArray(a.widgets)) {
                            result.widgets = {};
                            var allowed = alloyCaptureActivityWidgets();
                            Object.keys(allowed).forEach(function(k) {
                                var v = a.widgets[k];
                                if (typeof v === typeof allowed[k] && (typeof v === "boolean" || isFinite(v))) result.widgets[k] = v;
                            });
                        }
                        return result;
                    });
                    if (Array.isArray(pd.ncCcRows)) {
                        var seenK = Array.isArray(pd.ncCcKeysSeen) ? pd.ncCcKeysSeen
                        : ["bright", "vol", "mic", "wifi", "bt", "dark", "dnd", "term", "shot"];
                        globalState.ncCcKeys.forEach(function (k) { if (seenK.indexOf(k) === -1) globalState.ncCcAdd(k); });
                    }
                } catch (e) {}
            }
        }
    }

    // First run only: the default desktop widget layout was made on 1920x1080 between the
    // top bar and the bottom bar; spread it over the real screen's free area instead.
    function fitDefaultWidgetsToScreen() {
        var scr = Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
        if (!scr || scr.width <= 0 || scr.height <= 0) return;
        var top = globalState.barSize + 8;
        var bb = globalState.extraBarAt("bottom");
        var bottom = bb ? bb.size + 8 : 8;
        var rx = (scr.width - 16) / (1920 - 16);
        var ry = (scr.height - top - bottom) / (1080 - top - bottom);
        if (Math.abs(rx - 1) < 0.02 && Math.abs(ry - 1) < 0.02) return;
        var k = Math.min(rx, ry);
        var re = /Widget(X|Y|W|H|Scale)(Desktop)?$/;
        var keys = Object.keys(collectPrefs());
        keys.forEach(function (key) {
            var m = re.exec(key);
            if (!m || typeof globalState[key] !== "number") return;
            var v = globalState[key];
            if (m[1] === "X") globalState[key] = Math.round(8 + (v - 8) * rx);
            else if (m[1] === "Y") globalState[key] = Math.round(top + (v - top) * ry);
            else if (m[1] === "Scale") globalState[key] = Math.round(v * k * 1000) / 1000;
            else globalState[key] = Math.round(v * k);
        });
    }

    function applyAlloyWidgetPrefs(data) {
        _applyPrefRules(data, PrefsRules.desktop);
    }

    function applyPrefsData(data) {
        if (!data || typeof data !== "object") return;
        _applyPrefRules(data, PrefsRules.general);
        if (typeof data.islandAutoHide === "boolean") {
            globalState.islandAutoHide = data.islandAutoHide;
            globalState.islandAutoHideRevealed = !data.islandAutoHide;
        }
        globalState.shellMode = (data.shellMode === "notch" || data.shellMode === "pills") ? data.shellMode : "island";
        _applyPrefRules(data, PrefsRules.appearance);
        _applyLayoutPrefs(data);
        _applyPrefRules(data, PrefsRules.desktop);
        _mergeBoolPrefs(data, "gamingModules");
        _applyWpTransPrefs(data);
        _applyPrefRules(data, PrefsRules.session);
        if (data.appIconOverrides && typeof data.appIconOverrides === "object" && !Array.isArray(data.appIconOverrides)) {
            var ov = {};
            for (var ik in data.appIconOverrides) {
                var iv = data.appIconOverrides[ik];
                if (typeof iv === "string" && (iv === "original" || iv === "letter" || /^glyph:[a-z0-9_]{1,48}$/.test(iv))) ov[ik] = iv;
            }
            globalState.appIconOverrides = ov;
        }
        if (data.appIconShapeOverrides && typeof data.appIconShapeOverrides === "object" && !Array.isArray(data.appIconShapeOverrides)) {
            var so = {};
            for (var sk in data.appIconShapeOverrides) if (typeof data.appIconShapeOverrides[sk] === "string") so[sk] = data.appIconShapeOverrides[sk];
            globalState.appIconShapeOverrides = so;
        }
        if (typeof data.eqPreset === "string") globalState.eqPreset = data.eqPreset;
        if (Array.isArray(data.eqCustomVals) && data.eqCustomVals.length === 8
            && data.eqCustomVals.every(function (v) { return typeof v === "number"; }))
            globalState.eqCustomVals = data.eqCustomVals.map(function (v) { return Math.max(0, Math.min(1, v)); });
        var wl = data.weatherLoc;
        if (wl && typeof wl === "object" && typeof wl.lat === "number" && typeof wl.lon === "number" && typeof wl.name === "string")
            globalState.weatherLoc = { gid: String(wl.gid || ""), level: Math.max(0, Math.min(2, wl.level | 0)), name: wl.name, sub: String(wl.sub || ""),
                                       cc: String(wl.cc || ""), a1: String(wl.a1 || ""), a2: String(wl.a2 || ""), lat: wl.lat, lon: wl.lon };
        for (var mgK in magnetLimits) {
            if (typeof data[mgK] === "number") globalState[mgK] = Math.round(Math.max(magnetLimits[mgK][0], Math.min(magnetLimits[mgK][1], data[mgK])));
        }
    }

    function _applyWpTransPrefs(data) {
        if (Array.isArray(data.wpTransWave) && data.wpTransWave.length === 2 && data.wpTransWave.every(function (v) { return typeof v === "number"; }))
            globalState.wpTransWave = data.wpTransWave.map(function (v) { return Math.max(1, Math.min(100, Math.round(v))); });
        if (Array.isArray(data.wpTransCurves)) {
            var cv = data.wpTransCurves.filter(WpTrans.validCurve).map(function (c) { return { name: c.name, b: WpTrans.clampBezier(c.b) }; });
            if (cv.length > 0) globalState.wpTransCurves = cv;
        }
        if (typeof data.wpTransCurve === "number")
            globalState.wpTransCurve = Math.max(0, Math.min(globalState.wpTransCurves.length - 1, Math.round(data.wpTransCurve)));
    }

    function _applyPrefRules(data, rules) {
        rules.forEach(function (r) {
            if (r[1] === "iffalse") { if (data[r[0]] === false) globalState[r[2]] = r[3]; return; }
            var v = PrefsRules.value(data[r[0]], r);
            if (v !== undefined) globalState[r[0]] = v;
        });
    }

    function _mergeBoolPrefs(data, key) {
        if (!data[key] || typeof data[key] !== "object") return;
        var merged = Object.assign({}, globalState[key]);
        for (var k in merged) if (typeof data[key][k] === "boolean") merged[k] = data[key][k];
        globalState[key] = merged;
    }

    function _applyLayoutPrefs(data) {
        _mergeBoolPrefs(data, "barModules");
        if (Array.isArray(data.barLayoutIsland)) globalState.barLayoutIsland = data.barLayoutIsland;
        if (data.barLayoutNotch && typeof data.barLayoutNotch === "object") globalState.barLayoutNotch = data.barLayoutNotch;
        if (typeof data.barSize === "number") globalState.barSize = globalState.clampBarSize(data.barSize);
        if (Array.isArray(data.extraBars)) globalState.extraBars = data.extraBars;
        if (typeof data.barModuleGap === "number") globalState.barModuleGap = Math.max(0, Math.min(globalState.barGapMax, Math.round(data.barModuleGap)));
        globalState.sanitizeExtraBars();
        globalState.sanitizeBarLayouts();
        if (data.barLayoutVersion !== 2) globalState.migrateHiddenModules();
        globalState.barLayoutVersion = 2;
        if (Array.isArray(data.ncCcRows))    globalState.ncCcRows    = data.ncCcRows;
        if (Array.isArray(data.ncDashOrder)) globalState.ncDashOrder = data.ncDashOrder;
        if (Array.isArray(data.ncCcRows) || Array.isArray(data.ncDashOrder)) globalState.sanitizeNcLayout();
        if (Array.isArray(data.pinnedApps)) globalState.pinnedApps = data.pinnedApps.filter(function (c) { return typeof c === "string"; });
        if (data.taskbarPinsVersion !== 1) {
            var oldPins = globalState.pinnedApps;
            globalState.pinnedApps = globalState.taskbarSystemPins.concat(oldPins.filter(function (c) { return globalState.taskbarSystemPins.indexOf(c) === -1; }));
        }
    }

    Process {
        id: prefsSaver
        command: ["bash", "-c",
        "umask 077; d=\"$HOME/.config/quickshell\"; mkdir -p \"$d\" && t=$(mktemp \"$d/prefs.json.XXXXXX\") && { cat > \"$t\" && mv -f \"$t\" \"$d/prefs.json\" || { rm -f \"$t\"; exit 1; }; }"
        ]
        running: false
        stdinEnabled: true
        property bool _busy: false
        property string _pending: ""
        onRunningChanged: {
            if (!running) {
                prefsSaver._busy = false;
                prefsSaver.stdinEnabled = true;
                if (prefsSaver._pending !== "") {
                    var p = prefsSaver._pending;
                    prefsSaver._pending = "";
                    prefsSaver._doSave(p);
                }
            }
        }
        function _doSave(json) {
            if (prefsSaver._busy) { prefsSaver._pending = json; return; }
            prefsSaver._busy = true;
            prefsSaver.running = true;
            prefsSaver.write(json);
            prefsSaver.stdinEnabled = false;
        }
    }

    function collectPrefs() {
        return ({ language: globalState.language, colorMode: globalState.colorMode, motionScheme: globalState.motionScheme, m3Speed: globalState.m3Speed, m3Bounce: globalState.m3Bounce, m3AccentShape: globalState.m3AccentShape, m3CornerScale: globalState.m3CornerScale, m3CornerControls: globalState.m3CornerControls, m3CornerBar: globalState.m3CornerBar, m3CornerPanels: globalState.m3CornerPanels, m3CornerWidgets: globalState.m3CornerWidgets, m3CornerLock: globalState.m3CornerLock, m3CornerApps: globalState.m3CornerApps, m3SwitchIcons: globalState.m3SwitchIcons, m3Wavy: globalState.m3Wavy, m3ProgressThickness: globalState.m3ProgressThickness, m3SliderScale: globalState.m3SliderScale, m3Emphasis: globalState.m3Emphasis, paletteSource: globalState.paletteSource, presetPaletteKey: globalState.presetPaletteKey, presetApplyQuickshell: globalState.presetApplyQuickshell, presetApplyKitty: globalState.presetApplyKitty, termPaletteMode: globalState.termPaletteMode, glassMode: globalState.glassMode, glassQuickshellEnabled: globalState.glassQuickshellEnabled, glassKittyEnabled: globalState.glassKittyEnabled, glassQuickshellOpacity: globalState.glassQuickshellOpacity, topBarPosition: globalState.topBarPosition, islandAutoHide: globalState.islandAutoHide, barModules: globalState.barModules, pinnedApps: globalState.pinnedApps, taskbarPinsVersion: 1, borderSize: globalState.borderSize, shadowEnabled: globalState.shadowEnabled, shadowRange: globalState.shadowRange, shadowIntensity: globalState.shadowIntensity, shellShadowEnabled: globalState.shellShadowEnabled, shellShadowIsland: globalState.shellShadowIsland, shellShadowNotch: globalState.shellShadowNotch, shellShadowPanels: globalState.shellShadowPanels, shellShadowWidgets: globalState.shellShadowWidgets, shellShadowNotifs: globalState.shellShadowNotifs, shellShadowGaming: globalState.shellShadowGaming, shellShadowLock: globalState.shellShadowLock, shellShadowRange: globalState.shellShadowRange, shellShadowIntensity: globalState.shellShadowIntensity, cornerRounding: globalState.cornerRounding, panelBorderEnabled: globalState.panelBorderEnabled, panelBorderSize: globalState.panelBorderSize, layoutMode: globalState.layoutMode, allFloating: globalState.allFloating, wifiShowArrows: globalState.wifiShowArrows, wifiShowSpeed: globalState.wifiShowSpeed, taskbarHoverFx: globalState.taskbarHoverFx, taskbarWaveLift: globalState.taskbarWaveLift, taskbarWaveReach: globalState.taskbarWaveReach, shellMode: globalState.shellMode, clockFormat24h: globalState.clockFormat24h, notificationSoundPath: globalState.notificationSoundPath, notificationSoundVolume: globalState.notificationSoundVolume, wallpaperFpsLimit: globalState.wallpaperFpsLimit, wpTransType: globalState.wpTransType, wpTransAngle: globalState.wpTransAngle, wpTransPosX: globalState.wpTransPosX, wpTransPosY: globalState.wpTransPosY, wpTransDuration: globalState.wpTransDuration, wpTransFps: globalState.wpTransFps, wpRevealUi: globalState.wpRevealUi, wpTransWave: globalState.wpTransWave, wpTransCurves: globalState.wpTransCurves, wpTransCurve: globalState.wpTransCurve, musicWidgetX: globalState.musicWidgetX, musicWidgetY: globalState.musicWidgetY, weatherWidgetX: globalState.weatherWidgetX, weatherWidgetY: globalState.weatherWidgetY, clockWidgetXDesktop: globalState.clockWidgetXDesktop, clockWidgetYDesktop: globalState.clockWidgetYDesktop, calWidgetXDesktop: globalState.calWidgetXDesktop, calWidgetYDesktop: globalState.calWidgetYDesktop, weatherWidgetScale: globalState.weatherWidgetScale, clockWidgetScaleDesktop: globalState.clockWidgetScaleDesktop, calWidgetScaleDesktop: globalState.calWidgetScaleDesktop, musicWidgetW: globalState.musicWidgetW, musicWidgetH: globalState.musicWidgetH, clockDetailWidgetX: globalState.clockDetailWidgetX, clockDetailWidgetY: globalState.clockDetailWidgetY, weatherDetailWidgetX: globalState.weatherDetailWidgetX, weatherDetailWidgetY: globalState.weatherDetailWidgetY, clockDetailWidgetW: globalState.clockDetailWidgetW, clockDetailWidgetH: globalState.clockDetailWidgetH, weatherDetailWidgetW: globalState.weatherDetailWidgetW, weatherDetailWidgetH: globalState.weatherDetailWidgetH, clockDetailWidgetEnabled: globalState.clockDetailWidgetEnabled, weatherDetailWidgetEnabled: globalState.weatherDetailWidgetEnabled, cpuWidgetX: globalState.cpuWidgetX, cpuWidgetY: globalState.cpuWidgetY, ramWidgetX: globalState.ramWidgetX, ramWidgetY: globalState.ramWidgetY, diskWidgetX: globalState.diskWidgetX, diskWidgetY: globalState.diskWidgetY, cpuWidgetScale: globalState.cpuWidgetScale, ramWidgetScale: globalState.ramWidgetScale, diskWidgetScale: globalState.diskWidgetScale, cpuWidgetEnabled: globalState.cpuWidgetEnabled, ramWidgetEnabled: globalState.ramWidgetEnabled, diskWidgetEnabled: globalState.diskWidgetEnabled, sysWidgetX: globalState.sysWidgetX, sysWidgetY: globalState.sysWidgetY, sysWidgetScale: globalState.sysWidgetScale, sysWidgetEnabled: globalState.sysWidgetEnabled, gpuWidgetX: globalState.gpuWidgetX, gpuWidgetY: globalState.gpuWidgetY, gpuWidgetScale: globalState.gpuWidgetScale, gpuWidgetEnabled: globalState.gpuWidgetEnabled, chargeWidgetX: globalState.chargeWidgetX, chargeWidgetY: globalState.chargeWidgetY, chargeWidgetScale: globalState.chargeWidgetScale, chargeWidgetEnabled: globalState.chargeWidgetEnabled, dateWidgetX: globalState.dateWidgetX, dateWidgetY: globalState.dateWidgetY, dateWidgetScale: globalState.dateWidgetScale, dateWidgetEnabled: globalState.dateWidgetEnabled, bigTimeWidgetX: globalState.bigTimeWidgetX, bigTimeWidgetY: globalState.bigTimeWidgetY, bigTimeWidgetScale: globalState.bigTimeWidgetScale, bigTimeWidgetEnabled: globalState.bigTimeWidgetEnabled, digiClockWidgetX: globalState.digiClockWidgetX, digiClockWidgetY: globalState.digiClockWidgetY, digiClockWidgetW: globalState.digiClockWidgetW, digiClockWidgetH: globalState.digiClockWidgetH, digiClockWidgetEnabled: globalState.digiClockWidgetEnabled, digiClockShowDate: globalState.digiClockShowDate, mediaPillWidgetX: globalState.mediaPillWidgetX, mediaPillWidgetY: globalState.mediaPillWidgetY, mediaPillWidgetScale: globalState.mediaPillWidgetScale, mediaPillWidgetEnabled: globalState.mediaPillWidgetEnabled, countdownWidgetX: globalState.countdownWidgetX, countdownWidgetY: globalState.countdownWidgetY, countdownWidgetScale: globalState.countdownWidgetScale, countdownWidgetEnabled: globalState.countdownWidgetEnabled, weatherPillsWidgetX: globalState.weatherPillsWidgetX, weatherPillsWidgetY: globalState.weatherPillsWidgetY, weatherPillsWidgetScale: globalState.weatherPillsWidgetScale, weatherPillsWidgetEnabled: globalState.weatherPillsWidgetEnabled, lyricsCardWidgetX: globalState.lyricsCardWidgetX, lyricsCardWidgetY: globalState.lyricsCardWidgetY, lyricsCardWidgetScale: globalState.lyricsCardWidgetScale, lyricsCardWidgetEnabled: globalState.lyricsCardWidgetEnabled, lyricsLineWidgetX: globalState.lyricsLineWidgetX, lyricsLineWidgetY: globalState.lyricsLineWidgetY, lyricsLineWidgetScale: globalState.lyricsLineWidgetScale, lyricsLineWidgetEnabled: globalState.lyricsLineWidgetEnabled, lyricsBubbleWidgetX: globalState.lyricsBubbleWidgetX, lyricsBubbleWidgetY: globalState.lyricsBubbleWidgetY, lyricsBubbleWidgetScale: globalState.lyricsBubbleWidgetScale, lyricsBubbleWidgetEnabled: globalState.lyricsBubbleWidgetEnabled, lyricsPlainWidgetX: globalState.lyricsPlainWidgetX, lyricsPlainWidgetY: globalState.lyricsPlainWidgetY, lyricsPlainWidgetW: globalState.lyricsPlainWidgetW, lyricsPlainWidgetH: globalState.lyricsPlainWidgetH, lyricsPlainWidgetEnabled: globalState.lyricsPlainWidgetEnabled, musicBarView: globalState.musicBarView, lyricsOnlineFallback: globalState.lyricsOnlineFallback, musicFsCavaEnabled: globalState.musicFsCavaEnabled, musicFsCavaHeight: globalState.musicFsCavaHeight, musicFsCavaIntensity: globalState.musicFsCavaIntensity, musicFsCavaWaves: globalState.musicFsCavaWaves, musicFsCavaFps: globalState.musicFsCavaFps, musicLyricsTrMode: globalState.musicLyricsTrMode, musicLyricsTrLang: globalState.musicLyricsTrLang, musicLyricsTrEngine: globalState.musicLyricsTrEngine, musicLyricsTrContext: globalState.musicLyricsTrContext, musicWidgetEnabled: globalState.musicWidgetEnabled, weatherWidgetEnabled: globalState.weatherWidgetEnabled, clockWidgetEnabledDesktop: globalState.clockWidgetEnabledDesktop, calWidgetEnabledDesktop: globalState.calWidgetEnabledDesktop, clockShowHandsDesktop: globalState.clockShowHandsDesktop, clockShowNumbersDesktop: globalState.clockShowNumbersDesktop, clockCircleStyleDesktop: globalState.clockCircleStyleDesktop, weatherShowFeelsLike: globalState.weatherShowFeelsLike, weatherShowHumidity: globalState.weatherShowHumidity, weatherShowWind: globalState.weatherShowWind, calShowDayMonth: globalState.calShowDayMonth, calShowYear: globalState.calShowYear, musicShowAlbumArt: globalState.musicShowAlbumArt, musicShowProgressBar: globalState.musicShowProgressBar, musicCompactMode: globalState.musicCompactMode, barLayoutIsland: globalState.barLayoutIsland, barLayoutNotch: globalState.barLayoutNotch, barSize: globalState.barSize, barModuleGap: globalState.barModuleGap, extraBars: globalState.extraBars, barLayoutVersion: globalState.barLayoutVersion, desktopCavaEnabled: globalState.desktopCavaEnabled, desktopCavaEdge: globalState.desktopCavaEdge, desktopCavaFront: globalState.desktopCavaFront, desktopCavaStyle: globalState.desktopCavaStyle, desktopCavaResolution: globalState.desktopCavaResolution, desktopCavaHeight: globalState.desktopCavaHeight, desktopCavaRadius: globalState.desktopCavaRadius, desktopCavaGap: globalState.desktopCavaGap, lockClockStyle: globalState.lockClockStyle, lockClockShowHands: globalState.lockClockShowHands, lockClockShowNumbers: globalState.lockClockShowNumbers, lockClockScale: globalState.lockClockScale, lockClockFontScale: globalState.lockClockFontScale, lockClockFontKey: globalState.lockClockFontKey, lockLayout: globalState.lockLayout, lockBlurLevel: globalState.lockBlurLevel, lockCavaEnabled: globalState.lockCavaEnabled, lockCavaEdge: globalState.lockCavaEdge, lockCavaStyle: globalState.lockCavaStyle, fontPrimaryKey: globalState.fontPrimaryKey, fontSecondaryKey: globalState.fontSecondaryKey, fontScale: globalState.fontScale, clipPinned: globalState.clipPinned, clipHistoryLimit: globalState.clipHistoryLimit, ncCcRows: globalState.ncCcRows, ncDashOrder: globalState.ncDashOrder, ncCcKeysSeen: globalState.ncCcKeys, recFps: globalState.recFps, recResolution: globalState.recResolution, recMic: globalState.recMic, recRegion: globalState.recRegion, gamingEscOnOpen: globalState.gamingEscOnOpen, gamingFloating: globalState.gamingFloating, gamingFloatX: globalState.gamingFloatX, gamingFloatY: globalState.gamingFloatY, gamingFloatOpacity: globalState.gamingFloatOpacity, gamingModules: globalState.gamingModules, parallaxEnabled: globalState.parallaxEnabled, parallaxZoom: globalState.parallaxZoom, parallaxStrength: globalState.parallaxStrength, parallaxWidgets: globalState.parallaxWidgets, parallaxWidgetStrength: globalState.parallaxWidgetStrength, canvasInvertPan: globalState.canvasInvertPan, canvasInertia: globalState.canvasInertia, canvasZoom: globalState.canvasZoom, canvasInertiaTime: globalState.canvasInertiaTime, canvasInertiaMaxDist: globalState.canvasInertiaMaxDist, magnetEnabled: globalState.magnetEnabled, magnetMove: globalState.magnetMove, magnetResize: globalState.magnetResize, magnetResnap: globalState.magnetResnap, magnetAlign: globalState.magnetAlign, magnetNoAnim: globalState.magnetNoAnim, magnetGap: globalState.magnetGap, magnetSnapDist: globalState.magnetSnapDist, magnetBreakAway: globalState.magnetBreakAway, magnetBreakInto: globalState.magnetBreakInto, eyeCare: globalState.eyeCare, uiSoundsEnabled: globalState.uiSoundsEnabled, powerConfirmEnabled: globalState.powerConfirmEnabled, powerConfirmSeconds: globalState.powerConfirmSeconds, powerConfirmShowOthers: globalState.powerConfirmShowOthers, idleAction: globalState.idleAction, idleTimeout: globalState.idleTimeout, idleFullscreenBlock: globalState.idleFullscreenBlock, idleWindowedMedia: globalState.idleWindowedMedia, idleGamepad: globalState.idleGamepad, idleRespectInhibitors: globalState.idleRespectInhibitors, eqPreset: globalState.eqPreset, eqCustomVals: globalState.eqCustomVals, appIconStyle: globalState.appIconStyle, appIconStroke: globalState.appIconStroke, appIconSymbolic: globalState.appIconSymbolic, appIconFallback: globalState.appIconFallback, appIconOverrides: globalState.appIconOverrides, appIconShape: globalState.appIconShape, appIconShapeOverrides: globalState.appIconShapeOverrides, appIconShapeScale: globalState.appIconShapeScale, appIconGlyphScale: globalState.appIconGlyphScale, appIconSizeLinked: globalState.appIconSizeLinked, weatherLocMode: globalState.weatherLocMode, weatherLoc: globalState.weatherLoc, calHolidays: globalState.calHolidays, calObservances: globalState.calObservances });
    }

    function shellSavePrefs() { savePrefs(); }

    function savePrefs() {
        var obj = collectPrefs();
        obj.alloySnapPreview = globalState.alloySnapPreview;
        obj.alloyZoneDrop = globalState.alloyZoneDrop;
        obj.alloyArchiveEnabled = globalState.alloyArchiveEnabled;
        obj.alloyPrivacyHistoryEnabled = globalState.alloyPrivacyHistoryEnabled;
        obj.alloyClipboardExpiryHours = globalState.alloyClipboardExpiryHours;
        obj.alloyGlassEnabled = globalState.alloyGlassEnabled;
        obj.alloyGlassOpacity = globalState.alloyGlassOpacity;
        obj.alloyOutlineStrength = globalState.alloyOutlineStrength;
        obj.alloyWidgetOutlines = globalState.alloyWidgetOutlines;
        obj.alloyNote = globalState.alloyNote;
        obj.alloyRules = globalState.alloyRules;
        obj.alloyRulesPaused = globalState.alloyRulesPaused;
        obj.alloyQuietRecording = globalState.alloyQuietRecording;
        obj.alloyQuietGaming = globalState.alloyQuietGaming;
        obj.alloyQuietLowBattery = globalState.alloyQuietLowBattery;
        obj.alloyQuietOnBattery = globalState.alloyQuietOnBattery;
        obj.alloyActivities = globalState.alloyActivities;
        prefsSaver._doSave(JSON.stringify(obj));
        profileStore.recordLive(obj);
    }
}
