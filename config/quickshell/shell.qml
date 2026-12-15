//@ pragma Env QSG_RENDER_LOOP=basic
//@ pragma Env QT_AUDIO_BACKEND=pulseaudio
// PulseAudio backend: Qt's PipeWire backend pins streams to the device, bypassing the qs_eq filter
import QtQuick
import QtQuick.Window
import QtQuick.Effects
import QtQml.Models
import QtQuick.Shapes
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Notifications
import "ui"
import "theme"
import "i18n"
import "state"
import "services"
import "widgets"
import "settings"
import "panels"
import "windows"
import "lockscreen"
import "settingsapp"
import "frame"
import "gaming"
import "desktop"
import "colorpick"
import "fontstore"

ShellServices {
    readonly property var toastShadowRoot: toastShadowWindow.toastShadowRoot
    readonly property var ccGridComp: unifiedFrame.ccGridComp
    readonly property var ccMediaCardComp: unifiedFrame.ccMediaCardComp
    readonly property var ccTrayComp: unifiedFrame.ccTrayComp
    readonly property var perfMorphComp: unifiedFrame.perfMorphComp
    readonly property var btPromptFocusTimer: unifiedFrame.btPromptFocusTimer
    readonly property var cavaTimer: unifiedFrame.cavaTimer
    readonly property var desktopEmptyContextMenu: unifiedFrame.desktopEmptyContextMenu
    readonly property var frameRoot: unifiedFrame.frameRoot
    readonly property var islandAutoHideHideTimer: unifiedFrame.islandAutoHideHideTimer
    readonly property var islandControlLoader: unifiedFrame.islandControlLoader
    readonly property var mediaPanel: unifiedFrame.mediaPanel
    readonly property var ncSideHitArea: unifiedFrame.ncSideHitArea
    readonly property var ncSideHitHover: unifiedFrame.ncSideHitHover
    readonly property var topBarHover: unifiedFrame.topBarHover
    readonly property var wifiPasswordFocusTimer: unifiedFrame.wifiPasswordFocusTimer
    readonly property var gmPerfProc: gamingWindow.gmPerfProc
    readonly property var gmPerfReadProc: gamingWindow.gmPerfReadProc
    readonly property var desktopEditorPopup: desktopPopupsWindow.desktopEditorPopup
    readonly property var desktopResizeOverlay: desktopPopupsWindow.desktopResizeOverlay
    readonly property var desktopWidgetMenu: desktopPopupsWindow.desktopWidgetMenu
    readonly property var ccFloatPanel: ccFloatWindow.ccFloatPanel
    readonly property var notchControlLoader: ccFloatWindow.notchControlLoader

GlobalShortcut {
    id: toggleWallpaperPickerShortcut
    appid: "quickshell"
    name: "toggleWallpaperPicker"
    description: "Show/hide the wallpaper picker"
    onPressed: globalState.wallpaperPickerOpen = !globalState.wallpaperPickerOpen
}

GlobalShortcut {
    id: toggleLayoutModeShortcut
    appid: "quickshell"
    name: "toggleLayoutMode"
    description: "Alternar layout de tiling dwindle/master"
    onPressed: setLayoutMode(globalState.layoutMode === "dwindle" ? "master" : "dwindle")
}

GlobalShortcut {
    id: profileNextShortcut
    appid: "quickshell"
    name: "profileNext"
    description: "Switch to the next wallpaper with a profile"
    onPressed: cycleProfile(1)
}
GlobalShortcut {
    id: profilePrevShortcut
    appid: "quickshell"
    name: "profilePrev"
    description: "Switch to the previous wallpaper with a profile"
    onPressed: cycleProfile(-1)
}
GlobalShortcut {
    appid: "quickshell"
    name: "wallpaperNext"
    description: "Switch to the next wallpaper"
    onPressed: cycleWallpaper(1)
}
GlobalShortcut {
    appid: "quickshell"
    name: "wallpaperPrev"
    description: "Switch to the previous wallpaper"
    onPressed: cycleWallpaper(-1)
}
IpcHandler {
    target: "wallpapers"
    function next(): void { cycleWallpaper(1) }
    function prev(): void { cycleWallpaper(-1) }
}
IpcHandler {
    target: "profiles"
    function next(): void { cycleProfile(1) }
    function prev(): void { cycleProfile(-1) }
}

IpcHandler {
    target: "zoom"
    function status(): string { return JSON.stringify({width: unifiedFrame.width, height: unifiedFrame.height, contentW: unifiedFrame.contentW, zoomK: unifiedFrame.zoomK, screenWidth: unifiedFrame.screen.width, dpr: unifiedFrame.screen.devicePixelRatio, monitorScale: unifiedFrame.zoomMonitor ? unifiedFrame.zoomMonitor.scale : 0, notifiedScale: globalState.desktopZoom}); }
    function enabled(on: bool): void { setCanvasZoom(on); }
    function begin(): void {
        globalState.desktopZoomBusy = true
        zoomSettleTimer.restart()
    }
    function setScale(s: real): void {
        Hyprland.refreshMonitors();
        globalState.desktopZoomBusy = true
        globalState.desktopZoom = s > 0 ? s : 1.0
        zoomSettleTimer.restart()
    }
}
Timer {
    id: zoomSettleTimer
    interval: 450
    onTriggered: globalState.desktopZoomBusy = false
}

Connections {
    target: globalState
    function onSettingsOpenChanged() { if (globalState.settingsOpen) settingsFloatDelay.restart(); }
}
Timer { id: settingsFloatDelay; interval: 180; onTriggered: settingsFloatProcess.running = true }
Process {
    id: settingsFloatProcess
    command: ["python3", Quickshell.env("HOME") + "/.config/hypr/scripts/float_settings.py"]
}
IpcHandler {
    target: "sidepanel"
    function toggle(): void {
        if (globalState.mediaMenuOpen) {
            globalState.mediaPinned = false;
            globalState.mediaMenuOpen = false;
        } else {
            globalState.closeOthers("media");
            globalState.rightPanelPage = 0;
            globalState.mediaPinned = false;
            globalState.mediaMenuOpen = true;
        }
    }
}
IpcHandler {
    target: "settings"
    function open(): void { globalState.settingsOpen = true; }
    function close(): void { globalState.settingsOpen = false; }
}
IpcHandler {
    target: "frame"
    function setHeldHidden(v: bool): void {
        globalState.setFrameHeldHidden(v)
    }
}

IpcHandler {
    target: "capture"
    function toggle(): void {
        if (globalState.lockScreenActive) return;
        if (globalState.recBusy) { globalState.recStop(); return; }
        globalState.shotStart();
    }
}
IpcHandler {
    target: "recording"
    function start(microphone: bool): void {
        if (globalState.recBusy || globalState.lockScreenActive) return;
        globalState.recMic = microphone;
        globalState.recRegion = false;
        globalState.recStart("");
    }
    function stop(): void { globalState.recStop(); }
    function pause(): void { globalState.recTogglePause(); }
}

GlobalShortcut {
    id: toggleScreenRecordShortcut
    appid: "quickshell"
    name: "toggleScreenRecord"
    description: "Start/stop screen recording"
    onPressed: globalState.recToggle()
}
GlobalShortcut {
    id: pauseScreenRecordShortcut
    appid: "quickshell"
    name: "pauseScreenRecord"
    description: "Pause/resume screen recording"
    onPressed: globalState.recTogglePause()
}
GlobalShortcut {
    appid: "quickshell"
    name: "toggleControlCenter"
    description: "Open/close the floating Control Center"
    onPressed: globalState.toggleControlCenter()
}
IpcHandler {
    target: "controlcenter"
    function toggle(): void { globalState.toggleControlCenter() }
    function open(page: int): void { globalState.openNotchControl(0) }
    function close(): void { globalState.notchControlOpen = false }
}
IpcHandler {
    target: "appsearch"
    function isOpen(): bool { return globalState.notchSearchOpen; }
    function toggle(): void {
        if (globalState.notchSearchOpen) {
            globalState.notchSearchKeyboardOpen = false;
            globalState.notchSearchOpen = false;
            return;
        }
        globalState.closeOthers("notchSearch");
        globalState.notchControlOpen = false;
        globalState.notchSearchKeyboardOpen = true;
        globalState.notchSearchOpen = true;
    }
}
IpcHandler {
    target: "clipboard"
    function isOpen(): bool { return globalState.clipBulgeOpen; }
    function toggle(): void {
        if (globalState.clipBulgeOpen) {
            globalState.clipBulgeOpen = false;
            return;
        }
        globalState.openClipBulge(false)
    }
}
GlobalShortcut {
    id: toggleGamingShortcut
    appid: "quickshell"
    name: "toggleGamingPanel"
    description: "Open/close the gaming panel"
    onPressed: globalState.toggleGaming()
}
IpcHandler {
    target: "perf"
    function set(profile: string): void { gamingWindow.setPerfProfile(profile) }
}
IpcHandler {
    target: "gaming"
    function toggle(): void { globalState.toggleGaming() }
    function open(): void   { if (!globalState.gamingOpen) globalState.toggleGaming() }
    function close(): void  { if (globalState.gamingOpen) globalState.toggleGaming() }
}
IpcHandler {
    target: "screenrec"
    function toggle(): void { globalState.recToggle() }
    function pause(): void  { globalState.recTogglePause() }
    function stop(): void   { globalState.recStop() }
}
GlobalShortcut {
    appid: "quickshell"
    name: "toggleWindowSwitcher"
    description: "Workspace window switcher (Super+Tab)"
    onPressed: globalState.toggleWindowSwitcher()
}
IpcHandler {
    target: "switcher"
    function toggle(): void { globalState.toggleWindowSwitcher() }
}
WindowLoader {
    active: globalState.windowSwitcherOpen || globalState.windowSwitcherAlive
    source: Qt.resolvedUrl("apps/WindowSwitcherApp.qml")
}

GlobalShortcut {
    appid: "quickshell"
    name: "screenshotArea"
    description: "Screenshot of an area (Quickshell picker and annotation)"
    onPressed: globalState.shotStart()
}
IpcHandler {
    target: "screenshot"
    function area(): void { globalState.shotStart() }
    function full(): void { globalState.shotFull() }
}

GlobalShortcut {
    appid: "quickshell"
    name: "toggleFileExplorer"
    description: "Open/close the file explorer"
    onPressed: globalState.toggleFileExplorer()
}
IpcHandler {
    target: "files"
    function toggle(): void { globalState.toggleFileExplorer() }
    function open(path: string): void { globalState.openFileExplorer(path) }
    function close(): void { globalState.fileExplorerOpen = false }
    function reveal(path: string): void { globalState.revealInFileExplorer(path) }
    function pick(id: string, req: string): void { globalState.filePickOpen(id, req) }
    function pickCancel(id: string): void { globalState.filePickCancel(id) }
    function pickState(id: string): string { return globalState.filePickIndex(id) >= 0 ? "open" : "none" }
}
Instantiator {
    model: globalState.filePicks
    delegate: WindowLoader {
        required property string pid
        required property string req
        active: true
        initProps: ({ pickId: pid, pickJson: req })
        source: Qt.resolvedUrl("apps/FilePickerApp.qml")
    }
}
WindowLoader {
    active: globalState.fileExplorerOpen || globalState.fileExplorerAlive
    source: Qt.resolvedUrl("apps/FileExplorerApp.qml")
}
Instantiator {
    model: globalState.appWinsFiles
    delegate: WindowLoader { required property int winId; active: true; source: Qt.resolvedUrl("apps/FileExplorerApp.qml") }
}

GlobalShortcut {
    appid: "quickshell"
    name: "toggleTextEditor"
    description: "Open/close the text editor"
    onPressed: globalState.toggleTextEditor()
}
IpcHandler {
    target: "editor"
    function toggle(): void { globalState.toggleTextEditor() }
    function open(path: string): void { globalState.openTextEditor(path) }
    function close(): void { globalState.textEditorOpen = false }
}
WindowLoader {
    active: globalState.textEditorOpen || globalState.textEditorAlive
    source: Qt.resolvedUrl("apps/TextEditorApp.qml")
}
Instantiator {
    model: globalState.appWinsEditor
    delegate: WindowLoader { required property int winId; active: true; source: Qt.resolvedUrl("apps/TextEditorApp.qml") }
}

GlobalShortcut {
    appid: "quickshell"
    name: "toggleGallery"
    description: "Open the gallery (another window if one is already open)"
    onPressed: globalState.toggleGallery()
}
IpcHandler {
    target: "gallery"
    function toggle(): void { globalState.toggleGallery() }
    function open(): void   { globalState.openAppNewWindow("gallery") }
    function close(): void  { globalState.galleryOpen = false }
}
WindowLoader {
    active: globalState.galleryOpen || globalState.galleryAlive
    source: Qt.resolvedUrl("apps/GalleryApp.qml")
}
Instantiator {
    model: globalState.appWinsGallery
    delegate: WindowLoader { required property int winId; active: true; source: Qt.resolvedUrl("apps/GalleryApp.qml") }
}

GlobalShortcut {
    appid: "quickshell"
    name: "toggleMusicPlayer"
    description: "Open/close the music player"
    onPressed: globalState.toggleMusicPlayer()
}
IpcHandler {
    target: "music"
    function toggle(): void { globalState.toggleMusicPlayer() }
    function open(path: string): void { globalState.openMusicPlayer(path ? [path] : []) }
    function close(): void { globalState.musicPlayerOpen = false }
}
WindowLoader {
    active: globalState.musicPlayerOpen || globalState.musicPlayerAlive || globalState.musicPlaying
    source: Qt.resolvedUrl("apps/MusicPlayerApp.qml")
}

IpcHandler {
    target: "shadows"
    function reload(): void { globalState.shellShadowGen++ }
}

FrameShadowWindow { id: frameShadowWindow }

UnifiedFrame { id: unifiedFrame }

EdgeGap {
    edge: "top"
    edgeBase: unifiedFrame.barEdges.edgeSize("top")
    autoHideSensor: unifiedFrame.barEdges.autoHides("top")
}
EdgeGap {
    edge: "bottom"
    edgeBase: unifiedFrame.barEdges.edgeSize("bottom")
    autoHideSensor: unifiedFrame.barEdges.autoHides("bottom")
}
EdgeGap {
    edge: "left"
    edgeBase: unifiedFrame.barEdges.edgeSize("left")
    autoHideSensor: unifiedFrame.barEdges.autoHides("left")
}
EdgeGap {
    edge: "right"
    edgeBase: unifiedFrame.barEdges.edgeSize("right")
    autoHideSensor: unifiedFrame.barEdges.autoHides("right")
}

ScreenshotPopupWindow { id: ssPopupWindow }

ToastShadowWindow { id: toastShadowWindow }

ToastWindow { id: toastWindow }

Process {
    id: usernameProcess
    command: ["bash", "-c", "printf '%s\\t%s\\n' \"$USER\" \"$(getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1)\""]
    running: true
    stdout: SplitParser {
        onRead: (line) => {
            var f = line.split("\t");
            if (f[0].trim()) globalState.lockUsername = f[0].trim();
            globalState.lockRealName = (f[1] || "").trim();
        }
    }
}

IdleServices { id: idleServices }
AvatarServices { id: avatarServices }
AccountServices { id: accountServices }
PolkitServices { id: polkitServices }
IpcHandler {
    target: "askpass"
    function request(id: string, cmd: string, app: string, prompt: string): void { polkitServices.askpass(id, cmd, app, prompt) }
    function alive(id: string): string { return polkitServices.askpassAlive(id) ? "yes" : "no" }
    function cancel(id: string): void { polkitServices.askpassCancel(id) }
}
AppIconServices { id: appIconServices }

Timer {
    id: powerConfirmTimer
    interval: 1000
    repeat: true
    running: globalState.powerConfirmAction !== ""
    onTriggered: {
        if (globalState.powerConfirmRemaining > 1) globalState.powerConfirmRemaining--;
        else globalState.powerDialogChoose(globalState.powerConfirmAction);
    }
}

Timer { id: lockHoldTimer; interval: 360; repeat: false }
Connections {
    target: globalState
    function onLockScreenActiveChanged() { if (!globalState.lockScreenActive) lockHoldTimer.restart(); else lockHoldTimer.stop(); }
}
RecRegionPicker { id: recRegionLoader }

Timer { id: shotFreezeDelay; interval: 260; repeat: false; onTriggered: shotFreezeProc.running = true }
Process {
    id: shotFreezeProc
    running: false
    property string _out: ""
    command: ["bash", "-c",
        "D=$(xdg-user-dir PICTURES 2>/dev/null); [ -d \"$D\" ] || D=\"$HOME/Pictures\"; D=\"$D/Screenshots\"; mkdir -p \"$D\"\n" +
        "F=\"${XDG_RUNTIME_DIR:-/tmp}/qs-shot-freeze.png\"; rm -f \"$F\"\n" +
        "if [ -n \"$1\" ]; then grim -o \"$1\" \"$F\"; else grim \"$F\"; fi\n" +
        "[ -s \"$F\" ] || exit 1\n" +
        "printf '%s\\n%s\\n' \"$F\" \"$D\"\n",
        "qs-shot-freeze", globalState.shotMonitor]
    stdout: SplitParser { onRead: (line) => { shotFreezeProc._out += line + "\n"; } }
    onRunningChanged: {
        if (running) { _out = ""; return; }
        var l = _out.trim().split("\n");
        _out = "";
        if (l.length < 2 || l[0] === "") { globalState.shotPreparing = false; return; }
        globalState.shotFrozen = l[0];
        globalState.shotDir = l[1];
        globalState.shotNonce += 1;
        globalState.shotPreparing = false;
        globalState.shotPicking = true;
    }
}

ScreenshotOverlay { id: shotLoader }

ColorPalettes { id: colorPalettes }
FontStore { id: fontStore }
ColorPicker { id: colorPicker }
GlobalShortcut {
    appid: "quickshell"
    name: "colorPicker"
    description: "Pick a color from the screen"
    onPressed: colorPicker.start("")
}
IpcHandler {
    target: "colorpicker"
    function pick(): void { colorPicker.start("") }
}

WindowLoader {
id: eyeCareOverlayLoader
active: globalState.eyeCareOverlay
source: Qt.resolvedUrl("windows/EyeCareOverlay.qml")
}
LockScreen { id: lockScreenLoader }

Instantiator {
    id: settingsWindowLoader
    active: globalState.settingsOpen || globalState.settingsAlive
    model: [0]
    delegate: settingsWindowComp
}
Instantiator {
    model: globalState.appWinsSettings
    delegate: settingsWindowComp
}
Component {
    id: settingsWindowComp
    WindowLoader { active: true; source: Qt.resolvedUrl("settingsapp/SettingsWindow.qml") }
}

WallpaperPicker { id: wallpaperPickerLoader }

GreeterSync { }
SystemColorScheme { }

Process {
id: parallaxRecv
running: globalState.deferredReady && (globalState.parallaxEnabled || parallaxLayer.sceneId !== "")
command: ["setpriv", "--pdeathsig", "TERM", "python3", "-u", "-c", "import socket, os, sys, select\np = os.path.join(os.environ.get('XDG_RUNTIME_DIR') or '/tmp', 'qs-parallax.sock')\ntry: os.unlink(p)\nexcept OSError: pass\ns = socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM)\ns.bind(p); s.setblocking(False)\nwhile True:\n    select.select([s], [], [])\n    ax = ay = 0.0\n    while True:\n        try: d = s.recv(64)\n        except (BlockingIOError, InterruptedError): break\n        try:\n            a, b = d.split(); ax += float(a); ay += float(b)\n        except Exception: pass\n    if ax or ay:\n        sys.stdout.write('%.2f %.2f\\n' % (ax, ay)); sys.stdout.flush()\n"]
stdout: SplitParser {
  onRead: (line) => {
    var parts = line.trim().split(" ");
    if (parts.length !== 2) return;
    var dx = parseFloat(parts[0]), dy = parseFloat(parts[1]);
    if (isNaN(dx) || isNaN(dy)) return;
    parallaxLayer.addDelta(dx, dy);
  }
}
}

IpcHandler {
    target: "alloySnap"
    function show(monitor: string, x: int, y: int, w: int, h: int): void {
        if ((!globalState.alloySnapPreview && !globalState.alloyZoneDrop) || globalState.lockScreenActive || w <= 0 || h <= 0) return;
        globalState.alloySnapRect = {monitor: monitor, x: x, y: y, w: w, h: h};
        snapPreviewExpiry.restart();
    }
    function clear(): void { globalState.alloySnapRect = null; snapPreviewExpiry.stop(); }
}
Timer { id: snapPreviewExpiry; interval: 1200; onTriggered: globalState.alloySnapRect = null }
WindowLoader {
    active: (globalState.alloySnapPreview || globalState.alloyZoneDrop) && globalState.alloySnapRect !== null && !globalState.lockScreenActive
    source: Qt.resolvedUrl("windows/AlloySnapPreview.qml")
}

ParallaxLayer { id: parallaxLayer }

DesktopCavaLayer { id: desktopCavaLayer }

DesktopCavaLayer { id: desktopCavaLayerFront; front: true }

// Edit mode dim + preview background, under the widgets
DesktopEditBackdropWindow {}

DesktopShadowLayer { id: desktopShadowLayer }

DesktopWidgetLayer { id: desktopWidgetLayer }

DesktopPopupsWindow { id: desktopPopupsWindow }

ControlCenterShadowWindow { id: ccFloatShadowWindow }

ControlCenterFloatWindow { id: ccFloatWindow }

GamingShadowWindow { id: gamingShadowWindow }

GamingWindow { id: gamingWindow }

// Only exists while the desktop edit mode is active
DesktopWidgetConfigWindow {}
Timer { id: powerConfirmHold; interval: 320 }
Connections {
    target: globalState
    function onPowerConfirmActionChanged() { if (globalState.powerConfirmAction === "") powerConfirmHold.restart(); else powerConfirmHold.stop(); }
}
PowerConfirmDialog { id: powerConfirmLoader }
PolkitDialog {}
}
