import QtQuick
import "AlloyRules.js" as AlloyRules

// Shell-wide state; each base type in the chain holds one domain
PanelsState {
    // Activity data is global, not part of a wallpaper snapshot.
    property bool alloySnapPreview: false
    property bool alloyZoneDrop: false
    property var alloySnapRect: null
    property bool alloyArchiveEnabled: false
    property bool alloyPrivacyHistoryEnabled: false
    property var alloyPrivacyHistory: []
    property bool alloyPrivacyObserved: false
    property int alloyClipboardExpiryHours: 0
    property var alloyArchive: []
    property bool alloyGlassEnabled: true
    property real alloyGlassOpacity: 0.87
    property real alloyOutlineStrength: 0.65
    property bool alloyWidgetOutlines: true
    property var alloyActivities: []
    property string alloyNote: ""
    property var alloyRules: []
    property bool alloyRulesPaused: false
    readonly property var alloyRuleResult: AlloyRules.evaluate(alloyRules, {
        recording: recActive, gaming: gamingOpen, lowBattery: alloyLowBattery,
        focus: alloyFocusActive, powerKnown: hasBattery && battPrimed, plugged: batteryPlugged,
        camera: alloyPrivacyObserved && privCamActive, microphone: alloyPrivacyObserved && privMicActive,
        media: mediaStatus === "Playing"
    }, alloyRulesPaused)
    readonly property bool alloyEconomyWave: alloyRuleResult.economyWave
    property bool alloyQuietRecording: false
    property bool alloyQuietGaming: false
    property bool alloyQuietLowBattery: false
    property bool alloyQuietOnBattery: false
    readonly property bool alloyLowBattery: hasBattery && battPrimed && !batteryPlugged && batteryPercent <= battLowThreshold
    readonly property bool alloyRuleQuiet: (alloyQuietRecording && recActive)
        || (alloyQuietGaming && gamingOpen)
        || (alloyQuietLowBattery && alloyLowBattery)
        || (alloyQuietOnBattery && hasBattery && battPrimed && !batteryPlugged)
    function alloyApplyActivityRules(a) {
        dndEnabled = a.quiet === true;
        if (a.rules) {
            alloyQuietRecording = a.rules.recording === true;
            alloyQuietGaming = a.rules.gaming === true;
            alloyQuietLowBattery = a.rules.lowBattery === true;
            alloyQuietOnBattery = a.rules.onBattery === true;
        }
    }
    property double alloyFocusUntil: 0
    property bool alloyFocusActive: alloyFocusUntil > 0
    readonly property bool alloyEffectiveDnd: dndEnabled || alloyFocusActive || alloyRuleQuiet || alloyRuleResult.quiet
    readonly property bool alloyPrivacyRuleNeeded: !alloyRulesPaused && alloyRules.some(function(r) { return r.enabled && (r.trigger === "camera" || r.trigger === "microphone"); })
    readonly property bool alloyPrivacyVisible: settingsOpen && settingsSection === "privacy"
    function alloyStartFocus(minutes) {
        alloyFocusUntil = Date.now() + Math.max(1, Math.min(120, minutes)) * 60000;
    }
    function alloyStopFocus() { alloyFocusUntil = 0; }
    property real desktopZoom: 1.0
    property bool desktopZoomBusy: false
    property bool deferredReady:     false
    property bool prefsLoaded:       false
    property bool deferredLateReady: false
    readonly property int  icVisiblePage: islandControlOpen ? islandControlPage : -1
    readonly property int  ncVisiblePage: notchControlOpen  ? notchControlPage  : -1
    readonly property bool monitorStatsVisible: monBulgeOpen || icVisiblePage === 3 || (mediaMenuOpen && rightPanelPage === 0) || ((gamingOpen || gamingFloating) && !lockScreenActive)
    readonly property bool quickSlidersVisible: icVisiblePage === 0 || ncVisiblePage === 0 || (mediaMenuOpen && rightPanelPage === 0) || (gamingOpen && !lockScreenActive)
    readonly property bool fetchVisible: monBulgeOpen || calendarMenuOpen || settingsOpen

    readonly property bool cavaConsumerVisible: lockScreenActive || mediaMenuOpen || notchMediaOpen
                                              || (audioModuleVert && barModules.audio && mediaStatus === "Playing")

    readonly property bool waveConsumerVisible: lockScreenActive || monBulgeOpen || mediaMenuOpen || notchMediaOpen || battBulgeOpen ||
        icVisiblePage === 0 || icVisiblePage === 3 || ncVisiblePage === 0
}
