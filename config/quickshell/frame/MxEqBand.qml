import QtQuick
import ".."
import "../ui"

// Vertical EQ band (same API as widgets/EqBandRow); fill grows from the 0.5 = flat center line
Item {
    id: band
    required property string bandLabel
    property real displayVal: 0.5
    signal dragged(real v)
    signal dragActive(bool active)

    function animateTo(v) { bandAnim.stop(); bandAnim.from = displayVal; bandAnim.to = Math.max(0, Math.min(1, v)); bandAnim.start(); }
    function resetAndAnimate(v) { bandAnim.stop(); displayVal = 0.5; bandAnim.from = 0.5; bandAnim.to = Math.max(0, Math.min(1, v)); bandAnim.start(); }
    function setInstant(v) { bandAnim.stop(); displayVal = Math.max(0, Math.min(1, v)); }
    NumberAnimation { id: bandAnim; target: band; property: "displayVal"; duration: 520; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.springCurveFast }

    readonly property real trackH: height - label.height - 6
    readonly property real handleY: (1 - displayVal) * trackH        // center of the handle
    readonly property bool active: bandMa.pressed || bandMa.containsMouse
    Spring { id: bandW; token: "spatialFast"; target: bandMa.pressed ? 0.8 : 1 }

    Rectangle {
        id: track
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(band.width - 4, 26)
        height: band.trackH
        radius: width / 2
        color: m3.cardTileHi
        Rectangle {
            readonly property real c: track.height / 2
            readonly property real y0: Math.min(c, band.handleY + 5)
            readonly property real y1: Math.max(c, band.handleY - 5)
            x: 0; width: parent.width
            y: y0
            height: Math.max(0, y1 - y0)
            radius: Math.min(width / 2, height / 2)
            color: band.displayVal >= 0.5 ? m3.primary : m3.tertiary
            opacity: 0.9
        }
        Rectangle { anchors.centerIn: parent; width: parent.width * 0.4; height: 2; radius: 1; color: m3.outline; opacity: 0.6 }
    }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: (track.width + 10) * bandW.value
        height: band.active ? 8 : 6
        Behavior on height { M3SpringAnim { token: "spatialFast" } }
        y: band.handleY - height / 2
        radius: height / 2
        color: band.displayVal >= 0.5 ? m3.primary : m3.tertiary
        border.width: 2
        border.color: m3.cardBase
    }
    Text {
        id: label
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        text: band.bandLabel
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(9 * globalState.fontScale); font.weight: Font.Medium
        color: band.active ? m3.primary : m3.inkSurfaceVariant
    }
    MouseArea {
        id: bandMa
        width: parent.width; height: band.trackH
        hoverEnabled: true
        cursorShape: Qt.SizeVerCursor
        preventStealing: true
        function at(my) { return Math.max(0, Math.min(1, 1 - my / band.trackH)); }
        onPressed: (m) => { band.dragActive(true); band.setInstant(at(m.y)); band.dragged(band.displayVal); }
        onPositionChanged: (m) => { if (pressed) { band.setInstant(at(m.y)); band.dragged(band.displayVal); } }
        onReleased: band.dragActive(false)
        onCanceled: band.dragActive(false)
        onDoubleClicked: { band.animateTo(0.5); band.dragged(0.5); }
        onWheel: (w) => {
            var d = (w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x) > 0 ? 0.04 : -0.04;
            band.setInstant(band.displayVal + d); band.dragged(band.displayVal);
        }
    }
}
