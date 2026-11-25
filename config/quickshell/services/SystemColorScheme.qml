import QtQuick
import Quickshell

// Mirrors dark/light to the system (color_scheme_sync.sh) so "follow system" apps switch too
Item {
    id: scs
    visible: false
    readonly property string mode: globalState.prefsLoaded ? (globalState.colorMode === "light" ? "light" : "dark") : ""
    onModeChanged: if (mode !== "") syncDebounce.restart()
    Timer {
        id: syncDebounce
        interval: 150; repeat: false
        onTriggered: Quickshell.execDetached(["bash", "-c", "exec bash \"" + scriptsDir + "/color_scheme_sync.sh\" \"$1\"", "qs-color-scheme", scs.mode])
    }
}
