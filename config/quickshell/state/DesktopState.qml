import QtQuick
import Quickshell

// Desktop widgets, wallpaper, lockscreen, parallax, canvas and magnet settings
CaptureState {
    readonly property var currentWallpaperEntry: {
        var l = wallpaperList;
        for (var i = 0; i < l.length; i++) if (l[i].path === currentWallpaper) return l[i];
        return null;
    }

    function openWallpaperBrowser() {
        settingsSection = "wallpaper";
        settingsWpBrowse = true;
        settingsOpen = true;
    }

    function toggleWallpaperBrowser() {
        if (settingsOpen && settingsWpBrowse && settingsSection === "wallpaper") settingsOpen = false;
        else openWallpaperBrowser();
    }

    property bool   lockScreenActive: false
    property string lockUsername:     ""
    property string lockRealName:     ""
    readonly property string userDisplayName: lockRealName !== "" ? lockRealName : lockUsername
    readonly property string userAvatarPath: Quickshell.env("HOME") + "/.face"
    property int    userAvatarRev:    0
    property int    lastActivityMs:   0
    property int    lockMotiIdx:      0
    property bool wpFullscreenActive: false
    onLockScreenActiveChanged: updateWallpaperPauseState()

    onWpFullscreenActiveChanged: {
        updateWallpaperPauseState();
        if (!wpFullscreenActive) wpResumeRetry.restart();
    }

    property var    wallpaperList: []
    property bool   wallpaperLoaded: false
    property real musicWidgetX: 8
    property real musicWidgetY: 79
    property real weatherWidgetX: 122
    property real weatherWidgetY: 409
    property real clockWidgetXDesktop: 1362
    property real clockWidgetYDesktop: 79
    property real calWidgetXDesktop: 550
    property real calWidgetYDesktop: 481
    property real clockDetailWidgetX: 1045
    property real clockDetailWidgetY: 550
    property real weatherDetailWidgetX: 768
    property real weatherDetailWidgetY: 455
    property real cpuWidgetX: 940
    property real cpuWidgetY: 170
    property real ramWidgetX: 1210
    property real ramWidgetY: 400
    property real diskWidgetX: 1040
    property real diskWidgetY: 475
    property real sysWidgetX: 8
    property real sysWidgetY: 574
    property real gpuWidgetX: 1590
    property real gpuWidgetY: 404
    property real chargeWidgetX: 792
    property real chargeWidgetY: 165
    property real dateWidgetX: 1650
    property real dateWidgetY: 459
    property real bigTimeWidgetX: 791
    property real bigTimeWidgetY: 416
    property real digiClockWidgetX: 1259
    property real digiClockWidgetY: 732
    property real mediaPillWidgetX: 1430
    property real mediaPillWidgetY: 681
    property real countdownWidgetX: 550
    property real countdownWidgetY: 627
    property real weatherPillsWidgetX: 502
    property real weatherPillsWidgetY: 79
    property real lyricsCardWidgetX: 843
    property real lyricsCardWidgetY: 409
    property real lyricsLineWidgetX: 8
    property real lyricsLineWidgetY: 354
    property real lyricsBubbleWidgetX: 940
    property real lyricsBubbleWidgetY: 132
    property real weatherWidgetScale: 1.2455
    property real clockWidgetScaleDesktop: 2.4955
    property real calWidgetScaleDesktop: 1
    property real cpuWidgetScale: 1
    property real ramWidgetScale: 0.75
    property real diskWidgetScale: 1.25
    property real sysWidgetScale: 1.3303
    property real gpuWidgetScale: 1.25
    property real chargeWidgetScale: 1
    property real dateWidgetScale: 1
    property real bigTimeWidgetScale: 1.9955
    property real mediaPillWidgetScale: 1.4955
    property real countdownWidgetScale: 1
    property real weatherPillsWidgetScale: 0.9964
    property real lyricsCardWidgetScale: 1.1636
    property real lyricsLineWidgetScale: 1.2477
    property real lyricsBubbleWidgetScale: 1
    property real musicWidgetW: 494
    property real musicWidgetH: 275
    property real clockDetailWidgetW: 275
    property real clockDetailWidgetH: 275
    property real weatherDetailWidgetW: 385
    property real weatherDetailWidgetH: 385
    property bool desktopEditMode: false
    property bool desktopEditPrep: false
    property bool   parallaxEnabled:   false
    property real   parallaxZoom:      1.2
    property real   parallaxStrength:  0.15
    property var    parallaxOffsets:   ({})
    property bool   parallaxWidgets:   false
    property real   parallaxWidgetStrength: 0.45
    property bool   canvasInvertPan:   false
    property bool   canvasInertia:        true
    property bool   canvasZoom:           false
    property real   canvasInertiaTime:    1.0
    property real   canvasInertiaMaxDist: 0.6
    property bool   magnetEnabled:     true
    property bool   magnetMove:        true
    property bool   magnetResize:      true
    property bool   magnetResnap:      true
    property bool   magnetAlign:       true
    property bool   magnetNoAnim:      true
    property int    magnetGap:         7
    property int    magnetSnapDist:    16
    property int    magnetBreakAway:   22
    property int    magnetBreakInto:   70
    property bool musicWidgetEnabled:            true
    property bool   desktopCavaEnabled: true
    property string desktopCavaEdge:    "bottom"
    property bool   desktopCavaFront:   false
    property string desktopCavaStyle:   "bars"
    property int    desktopCavaResolution: 80
    property int    desktopCavaHeight:     212
    property int    desktopCavaRadius:     70
    property int    desktopCavaGap:        4
    property var    desktopCavaBars:    []
    property bool weatherWidgetEnabled:          false
    property bool clockWidgetEnabledDesktop:     true
    property bool calWidgetEnabledDesktop:       false
    property bool clockDetailWidgetEnabled:   false
    property bool weatherDetailWidgetEnabled: false
    property bool cpuWidgetEnabled:  false
    property bool ramWidgetEnabled:  false
    property bool diskWidgetEnabled: false
    property bool sysWidgetEnabled: true
    property bool gpuWidgetEnabled: false
    property bool chargeWidgetEnabled: false
    property bool dateWidgetEnabled: false
    property bool bigTimeWidgetEnabled: false
    property bool digiClockWidgetEnabled: false
    property real digiClockWidgetW: 643
    property real digiClockWidgetH: 242
    property bool digiClockShowDate: true
    property bool mediaPillWidgetEnabled: false
    property bool countdownWidgetEnabled: false
    property bool weatherPillsWidgetEnabled: true
    property bool lyricsCardWidgetEnabled: false
    property bool lyricsLineWidgetEnabled: true
    property bool lyricsBubbleWidgetEnabled: false
    property bool lyricsPlainWidgetEnabled: false
    property real lyricsPlainWidgetX: 1126
    property real lyricsPlainWidgetY: 79
    property real lyricsPlainWidgetW: 670
    property real lyricsPlainWidgetH: 904
    property bool clockShowHandsDesktop:   true
    property bool clockShowNumbersDesktop: true
    property bool clockCircleStyleDesktop: true
    property string lockClockStyle:       "gear"
    property bool   lockClockShowHands:   true
    property bool   lockClockShowNumbers: false
    property real   lockClockScale:     1.0
    property real   lockClockFontScale: 1.0
    property string lockClockFontKey:   "primary"

    readonly property string lockClockFont: (lockClockFontKey !== "primary" && fontResolved[lockClockFontKey] && fontResolved[lockClockFontKey].available)
                                            ? fontResolved[lockClockFontKey].family : fontPrimary

    property string lockLayout:         "vertical"
    property real   lockBlurLevel:      1.0
    property bool   lockCavaEnabled:    true
    property string lockCavaEdge:       "bottom"
    property string lockCavaStyle:      "bars"
    property bool weatherShowFeelsLike: false
    property bool weatherShowHumidity:  false
    property bool weatherShowWind:      false
    property bool calShowDayMonth: true
    property bool calShowYear:     false
    property bool musicShowAlbumArt:     true
    property bool musicShowProgressBar: true
    property bool musicCompactMode:      false
    property bool stopwatchRunning:   false
    property real stopwatchElapsedMs: 0
    property var  stopwatchLaps:      []

    function stopwatchStartPause() {
        stopwatchRunning = !stopwatchRunning;
    }

    function stopwatchLap() {
        if (!stopwatchRunning) return;
        var prevTotal = stopwatchLaps.length > 0 ? stopwatchLaps[stopwatchLaps.length - 1].totalMs : 0;
        var lap = { n: stopwatchLaps.length + 1, totalMs: stopwatchElapsedMs, splitMs: stopwatchElapsedMs - prevTotal };
        stopwatchLaps = stopwatchLaps.concat([lap]);
    }

    function stopwatchReset() {
        if (stopwatchRunning) return;
        stopwatchElapsedMs = 0;
        stopwatchLaps = [];
    }

    onDesktopEditModeChanged: if (!desktopEditMode) { shellShadowEditHold = true; shellShadowEditHoldTimer.restart(); }
}
