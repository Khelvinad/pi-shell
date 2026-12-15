import QtQuick
import Quickshell

BarLayoutState {
    property bool volumeMenuOpen:   false
    property bool sysMenuOpen:      false
    property bool powerMenuOpen:    false
    property bool   powerConfirmEnabled:    true
    property int    powerConfirmSeconds:    30
    property bool   powerConfirmShowOthers: true
    property string powerConfirmAction:     ""
    property int    powerConfirmRemaining:  0
    property string idleAction:             "lock"
    property int    idleTimeout:            300
    property bool   idleFullscreenBlock:    true
    property string idleWindowedMedia:      "lock"
    property bool   idleGamepad:            true
    property bool   idleRespectInhibitors:  false
    property string idleBlocker:            ""
    property int    idleDiagNonce:          0
    property var    idleDiag:               null

    readonly property var powerCmds: ({
        logout:   ["hyprctl", "dispatch", "hl.dsp.exit()"],
        restart:  ["systemctl", "reboot"],
        shutdown: ["systemctl", "poweroff"]
    })

    function runPowerAction(key) {
        powerConfirmAction = "";
        powerConfirmRemaining = 0;
        powerConfirmPreview = false;
        if (key === "lock") { lockScreenActive = true; closeAll(); return; }
        if (key === "sleep") {
            lockScreenActive = true; closeAll();
            Quickshell.execDetached(["bash", "-c", "sleep 0.8; systemctl suspend"]);
            return;
        }
        var c = powerCmds[key];
        if (c) Quickshell.execDetached(c);
    }

    function requestPowerAction(key) {
        if ((key === "restart" || key === "shutdown") && powerConfirmEnabled) {
            closeAll();
            powerConfirmRemaining = Math.max(1, powerConfirmSeconds);
            powerConfirmAction = key;
            return;
        }
        runPowerAction(key);
    }

    function cancelPowerConfirm() { powerConfirmAction = ""; powerConfirmRemaining = 0; powerConfirmPreview = false; }
    property bool powerConfirmPreview: false

    function previewPowerConfirm() {
        powerConfirmPreview = true;
        powerConfirmRemaining = Math.max(1, powerConfirmSeconds);
        powerConfirmAction = "shutdown";
    }

    function powerDialogChoose(key) {
        if (powerConfirmPreview) { cancelPowerConfirm(); return; }
        runPowerAction(key);
    }

    property bool calendarMenuOpen: false
    property bool mediaMenuOpen:    false
    property bool mediaPinned:      false
    property bool windowPreviewOpen: false
    property bool notchMediaOpen:   false
    property bool notchSearchOpen:  false
    property bool notchSearchKeyboardOpen: false
    property bool wsPreviewOpen:    false
    property bool   netBulgeOpen:   false
    property string netBulgeKind:   "wifi"
    property var    privCamDevs:      []
    property var    privMicDevs:      []
    readonly property bool privCamActive: privCamDevs.length > 0
    readonly property bool privMicActive: privMicDevs.length > 0
    readonly property bool privActive:    privCamActive || privMicActive
    property bool   privRevealed:     false
    property bool   privBulgeOpen:    false
    property bool   battBulgeOpen:    false
    property bool   weatherBulgeOpen: false
    property bool   clockBulgeOpen: false
    // bulge close delay while the pointer is still on a bar (off the bar each bulge uses its short delay)
    readonly property int bulgeCloseDelay: 700
    property bool   monBulgeOpen:     false
    property var    privIgnoreApps:   ["quickshell"]
    property int  wsPreviewId:      -1

    onActiveWorkspaceChanged: {
        windowPreviewOpen = false;
    }

    property string windowPreviewAddress: ""
    property string windowPreviewCls: ""
    property bool notifCenterExpanded: false
    property int  rightPanelPage:   0
    property int  cpModulesPage:    0
    property bool islandControlOpen: false
    property int  islandControlPage: 0
    onIslandControlPageChanged: if (islandControlPage === 1) islandControlPage = 0   // overview page removed
    property bool islandSearchOpen: false
    property bool notchControlOpen: false
    property bool ccFloat: true
    readonly property bool ncFusedOpen: notchControlOpen && !ccFloat

    function toggleControlCenter() {
        if (ccFloat) { toggleNotchControl(); return; }
        if (typeof unifiedFrame !== "undefined" && unifiedFrame.islandMode) toggleIslandControl();
        else toggleNotchControl();
    }

    property int  notchControlPage: 0
    property int  leftPanelPage:    0
    property bool mediaPendingClose: false
    property bool sysHovered:       false
    readonly property real cornerR: 14 * Math.max(0, Math.min(1.4, m3CornerBar))
    property bool brightnessMenuOpen: false
    property bool appLauncherOpen:  false
    property bool frameHidden:     false
    property bool profileMorphing:  false
    property bool profileFrameFade: false
    property bool profileFrameAnim: false
    property bool frameHeldHidden: false
    readonly property bool frameEffectivelyHidden: frameHidden || frameHeldHidden || (islandHiddenByAutoHide && extraBars.length === 0)

    function toggleFrameHidden() {
        frameHidden = !frameHidden;
        closeAll(true);
    }

    function setFrameHeldHidden(v) {
        frameHeldHidden = v;
        if (v) closeAll(true);
    }

    property bool islandAutoHideRevealed: false
    readonly property bool islandAutoHideActive: islandAutoHide
    // set by UnifiedFrame while a bulge or the island preview hangs off the host bar
    property bool primaryBulgeHeld: false
    property var islandAutoHideHover: ({})

    readonly property bool islandHiddenByAutoHide:
        islandAutoHideActive && !islandAutoHideRevealed && !desktopEditMode &&
        !islandControlOpen && !islandSearchOpen && !notchControlOpen && !primaryBulgeHeld &&
        !(privRevealed && hostBarHas("privacy"))

    function setIslandAutoHide(enabled) {
        if (islandAutoHide === enabled) return;
        islandAutoHide = enabled;
        islandAutoHideRevealed = !enabled;
        islandAutoHideHover = ({});
        islandAutoHideHideTimer.stop();
        savePrefs();
    }

    function islandAutoHideHovered() {
        for (var k in islandAutoHideHover) if (islandAutoHideHover[k]) return true;
        return false;
    }
    // several hover sources (edge sensor, island, ...) each report their own state
    function islandAutoHideSetHover(hovered, source) {
        var h = Object.assign({}, islandAutoHideHover);
        h[source || "bar"] = hovered;
        islandAutoHideHover = h;
        if (!islandAutoHideActive) return;
        if (islandAutoHideHovered()) {
            islandAutoHideHideTimer.stop();
            islandAutoHideRevealed = true;
        } else {
            islandAutoHideHideTimer.restart();
        }
    }

    onMediaMenuOpenChanged: {
        if (!mediaMenuOpen) {
            mediaPinned = false;
            if (wifiViewOpen)      closeWifiView();
            if (btDevicesViewOpen) closeBtDevicesView();
        }
    }

    readonly property var _closeAllFlags: ["volumeMenuOpen", "sysMenuOpen", "powerMenuOpen", "calendarMenuOpen", "mediaMenuOpen",
        "brightnessMenuOpen", "windowPreviewOpen", "notchMediaOpen", "notchSearchOpen", "wsPreviewOpen", "netBulgeOpen",
        "clipBulgeOpen", "privBulgeOpen", "battBulgeOpen", "weatherBulgeOpen", "monBulgeOpen", "clockBulgeOpen", "islandControlOpen", "islandSearchOpen", "notchControlOpen"]

    function closeAll(keepSettings) {
        if (lockScreenActive) return;
        _closeAllFlags.forEach(function (f) { globalState[f] = false; });
        if (!keepSettings) settingsOpen = false;
        if (btDevicesViewOpen) closeBtDevicesView();
        if (wifiViewOpen)      closeWifiView();
    }

    function toggleNotchControl() {
        if (lockScreenActive) return;
        if (notchControlOpen) {
            notchControlOpen = false;
        } else {
            closeAll(true);
            notchControlPage = 0;
            notchControlOpen = true;
        }
    }

    function openNotchControl(page) {
        if (lockScreenActive) return;
        notchControlPage = 0;              // only the control page is left
        if (!notchControlOpen) { closeAll(true); notchControlOpen = true; }
    }

    function toggleIslandControl() {
        if (lockScreenActive) return;
        if (ccFloat) { toggleNotchControl(); return; }
        if (islandControlOpen) {
            islandControlOpen = false;
        } else {
            closeAll();
            islandControlOpen = true;
            islandControlPage = 0;
        }
    }

    function openIslandControlPage(page) {
        if (lockScreenActive) return;
        if (page === 1) page = 0;          // the overview page was removed
        if (ccFloat) { openNotchControl(0); return; }
        if (islandControlOpen) {
            islandControlPage = page;
        } else {
            closeAll();
            islandControlOpen = true;
            islandControlPage = page;
        }
    }

    function peekWindowInstant(address) {
        if (!address) return;
        peekWindowsInstant([address]);
    }

    function peekWindowsInstant(addresses) {
        if (!addresses || addresses.length === 0) return;
        // one call for all of them; windowsMove is only switched off when a window really has to move
        Quickshell.execDetached(["/usr/bin/python3",
            Quickshell.env("HOME") + "/.config/hypr/scripts/peek_window.py", "peek-instant"].concat(addresses));
    }

    property var wdPeekedAddresses: []

    function wdDeclutterAll() {
        var ws = activeWorkspace;
        var addrs = [];
        for (var i = 0; i < openClients.length; i++) {
            var c = openClients[i];
            if (c.workspace === ws && c.floating) {
                addrs.push(c.address);
                Quickshell.execDetached(["/usr/bin/python3",
                    Quickshell.env("HOME") + "/.config/hypr/scripts/peek_window.py", "declutter", c.address]);
            }
        }
        wdPeekedAddresses = addrs;
    }

    function wdRestoreAll() {
        for (var i = 0; i < wdPeekedAddresses.length; i++) {
            Quickshell.execDetached(["/usr/bin/python3",
                Quickshell.env("HOME") + "/.config/hypr/scripts/peek_window.py", "restore", wdPeekedAddresses[i]]);
        }
        wdPeekedAddresses = [];
    }

    function toggleDesktopEditMode() {
        if (lockScreenActive) return;
        if (desktopEditMode) {
            desktopEditPrep = false;
            desktopEditMode = false;
            wdRestoreAll();
        } else if (!desktopEditPrep) {
            desktopEditPrep = true;
        }
    }

    function commitDesktopEditEnter() {
        if (!desktopEditPrep) return;
        desktopEditPrep = false;
        if (lockScreenActive) return;
        desktopEditMode = true;
        wdDeclutterAll();
    }

    function closeTopBar() {
        if (lockScreenActive) return;
        volumeMenuOpen     = false;
        sysMenuOpen        = false;
        powerMenuOpen      = false;
        brightnessMenuOpen = false;
        windowPreviewOpen  = false;
        notchMediaOpen     = false;
        wsPreviewOpen      = false;
        netBulgeOpen       = false;
    }

    function closeOthers(except) {
        if (lockScreenActive) return;
        if (except !== "volume")     volumeMenuOpen     = false;
        if (except !== "sys")        sysMenuOpen        = false;
        if (except !== "power")      powerMenuOpen      = false;
        if (except !== "calendar")   calendarMenuOpen   = false;
        if (except !== "brightness") brightnessMenuOpen = false;
        if (except !== "preview")    windowPreviewOpen  = false;
        if (except !== "notchMedia") notchMediaOpen     = false;
        if (except !== "notchSearch") notchSearchOpen   = false;
        if (except !== "wsPreview")  wsPreviewOpen      = false;
        if (except !== "net")        netBulgeOpen       = false;
        if (except !== "clip")       clipBulgeOpen      = false;
        if (except !== "priv")       privBulgeOpen      = false;
        if (except !== "batt")       battBulgeOpen      = false;
        if (except !== "weather")    weatherBulgeOpen   = false;
        if (except !== "mon")        monBulgeOpen       = false;
        if (except !== "clock")      clockBulgeOpen     = false;
    }
}
