import QtQuick
import Quickshell
import Quickshell.Io

// Exports this session's look to /var/lib/iridium-greeter/users/$USER for the login greeter
Item {
    id: gsync
    visible: false
    readonly property var palKeys: ["primary", "colorOnPrimary", "primaryCont", "surface", "surfaceElevated", "surfaceHigh",
        "surfacePop", "surfaceDeep", "surfaceLowest", "surfaceVar", "colorOnSurface", "colorOnSurfVar", "muted", "mutedDeep",
        "secondaryCont", "tertiary", "accent", "accentAlt", "error", "colorOnPrimaryCont", "colorOnSecondary",
        "colorOnSecondaryCont", "colorOnTertiary", "tertiaryCont", "colorOnTertiaryCont", "colorOnError", "errorCont",
        "colorOnErrorCont", "inverseSurface", "inverseOnSurface", "inversePrimary", "toggleOn", "positive", "deskPrimary",
        "deskOnSurface", "notifBase", "notifCard"]
    readonly property var gsKeys: ["colorMode", "motionScheme", "m3Speed", "m3Bounce", "m3AccentShape", "m3CornerScale",
        "m3CornerControls", "m3CornerBar", "m3CornerPanels", "m3CornerWidgets", "m3CornerLock", "m3SwitchIcons", "m3Wavy",
        "m3ProgressThickness", "m3SliderScale", "m3Emphasis", "glassMode", "fontPrimary", "fontSecondary", "fontScale",
        "language", "clockFormat24h", "lockClockStyle", "lockClockShowHands", "lockClockShowNumbers", "lockClockScale",
        "lockClockFont", "lockClockFontScale", "lockLayout", "lockBlurLevel"]
    readonly property string wallpaper: {
        var s = globalState.currentWallpaperStill !== "" ? globalState.currentWallpaperStill : globalState.currentWallpaper;
        return /\.(mp4|webm|mkv|mov|gif)$/i.test(s) ? "" : s;
    }
    readonly property string payload: {
        if (!globalState.prefsLoaded || pal.switching) return "";
        var p = {}, g = {};
        for (var i = 0; i < palKeys.length; i++) p[palKeys[i]] = String(pal[palKeys[i]]);
        for (var j = 0; j < gsKeys.length; j++) g[gsKeys[j]] = globalState[gsKeys[j]];
        return JSON.stringify({ version: 1, palette: p, gs: g });
    }
    onPayloadChanged: if (payload !== "") syncDebounce.restart()
    onWallpaperChanged: syncDebounce.restart()
    Connections { target: globalState; function onUserAvatarRevChanged() { syncDebounce.restart(); } }
    Timer {
        id: syncDebounce
        interval: 2000; repeat: false
        onTriggered: {
            if (gsync.payload === "") return;
            if (syncProc.running) { restart(); return; }
            syncProc.command = ["bash", "-c", "exec bash \"" + scriptsDir + "/greeter_sync.sh\" \"$1\"", "qs-greeter-sync", gsync.wallpaper];
            syncProc.stdinEnabled = true;
            syncProc.running = true;
            syncProc.write(gsync.payload + "\n");
            syncProc.stdinEnabled = false;
        }
    }
    Process {
        id: syncProc
        stderr: SplitParser { onRead: (line) => console.warn("[greeter-sync]", line) }
    }
}
