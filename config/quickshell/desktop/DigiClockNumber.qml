import QtQuick

// Two digits in a box cropped to their worst-case ink (measured by DigiClockFace), so lines stack tightly
Item {
    id: dcn
    property alias text: dcnText.text
    property alias color: dcnText.color
    property real px: 100
    property real boxW: 0
    property real boxH: 0
    property real penX: 0       // pen origin from the box's left edge (= -ink left of the widest-left digit)
    property real inkTop: 0     // ink top relative to the baseline (negative)
    width: boxW
    height: boxH
    Text {
        id: dcnText
        x: dcn.penX
        y: -(dcnFm.ascent + dcn.inkTop)
        font.family: globalState.fontPrimary; font.pixelSize: dcn.px; font.weight: Font.Black
        font.features: { "tnum": 1, "lnum": 1 }
    }
    FontMetrics { id: dcnFm; font: dcnText.font }
}
