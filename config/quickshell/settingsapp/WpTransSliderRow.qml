import QtQuick
import QtQuick.Layouts
import "../ui"

// Icon + label + value text over a fraction slider
ColumnLayout {
    id: wsr
    property string icon: ""
    property string label: ""
    property string valueText: ""
    property real frac: 0
    property int steps: 0
    signal moved(real frac)
    signal released()
    Layout.fillWidth: true
    spacing: 6

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Text {
            text: wsr.icon
            font.family: "Material Symbols Rounded"; font.pixelSize: 16
            color: pal.primary
        }
        Text {
            text: wsr.label
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: pal.colorOnSurfVar
            Layout.fillWidth: true
        }
        Text {
            text: wsr.valueText
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
            color: pal.muted
        }
    }
    FractionSlider {
        Layout.fillWidth: true
        value: wsr.frac
        steps: wsr.steps
        trackH: 14
        handleHOverride: 20
        height: 22
        activeColor: pal.toggleOn
        inactiveColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
        showBubble: false
        onFracMoved: (f) => wsr.moved(f)
        onFracReleased: wsr.released()
    }
}
