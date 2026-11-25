import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"
import "../controlcenter"

// Volume + brightness with the shell's standard sliders (same as the Control Center tiles)
Rectangle {
    id: gamingSlidersCard
    visible: gamingWindow.modOn("sliders")
    Layout.fillWidth: true
    implicitHeight: gmSliderCol.implicitHeight
    color: "transparent"

    ColumnLayout {
        id: gmSliderCol
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        spacing: 10

        CcMuteSlider {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            muted: globalState.isMuted
            icon: globalState.isMuted ? "" : ""
            level: globalState.rawVolumeValue / 100
            activeColor: globalState.isMuted ? Qt.darker(pal.error, 1.8) : pal.toggleOn
            // lighter empty track: the default one blends into this card's background
            inactiveColor: m3.surfaceContainerHighest
            onToggleMute: globalState.toggleMute()
            onPctMoved: (v) => setVolumePercent(v)
        }
        PercentSlider {
            Layout.fillWidth: true
            icon: ""
            property real displayPct: globalState.rawBrightness / 100
            value: displayPct
            trackH: 28
            handleHOverride: 38
            height: 40
            activeColor: pal.toggleOn
inactiveColor: m3.surfaceContainerHighest
            showBubble: true
            onPctPressed: { globalState.brightnessAdjusting = true; }
            onPctMoved: (v) => { globalState.setBrightness(v); }
            onPctReleased: { globalState.brightnessAdjusting = false; }
        }
    }
}
