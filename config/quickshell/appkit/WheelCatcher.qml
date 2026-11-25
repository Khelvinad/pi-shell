import QtQuick
import QtQuick.Window

MouseArea {
    id: wc
    readonly property var win: Window.window
    property var flick: null
    property real goal: 0
    property real step: !win ? 120 : (win.wheelStep !== undefined ? win.wheelStep : win.px(120))
    signal wheeled()
    anchors.fill: flick
    acceptedButtons: Qt.NoButton
    z: 50
    function maxY() { return Math.max(flick.originY, flick.originY + flick.contentHeight - flick.height); }
    onWheel: (w) => {
        if (!flick) return;
        wc.wheeled();
        var a = w.angleDelta.y, p = w.pixelDelta.y;
        if (a === 0 && p !== 0) {
            wcAnim.stop();
            flick.contentY = Math.max(flick.originY, Math.min(wc.maxY(), flick.contentY - p * 1.4));
            return;
        }
        var step = a / 120 * wc.step;
        var base = wcAnim.running ? wc.goal : flick.contentY;
        wc.goal = Math.max(flick.originY, Math.min(wc.maxY(), base - step));
        wcAnim.stop();
        wcAnim.from = flick.contentY;
        wcAnim.to = wc.goal;
        wcAnim.start();
    }
    NumberAnimation { id: wcAnim; target: wc.flick; property: "contentY"; duration: 220; easing.type: Easing.OutCubic }
}
