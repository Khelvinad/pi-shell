pragma ComponentBehavior: Bound
import QtQuick

MouseArea {
    id: wheelArea
    required property var ed
    required property var doc
    anchors.left: doc.gutter.left
    anchors.right: doc.flick.right
    anchors.top: doc.flick.top
    anchors.bottom: doc.flick.bottom
    acceptedButtons: Qt.NoButton
    z: 50
    property real goalY: 0
    property real goalX: 0
    onWheel: (w) => {
        if (w.modifiers & Qt.ControlModifier) {
            var dz = w.angleDelta.y > 0 ? 0.1 : (w.angleDelta.y < 0 ? -0.1 : 0);
            ed.zoom = Math.max(0.5, Math.min(3, Math.round((ed.zoom + dz) * 10) / 10));
            return;
        }
        var ay = w.angleDelta.y, ax = w.angleDelta.x, py = w.pixelDelta.y, pxx = w.pixelDelta.x;
        if (w.modifiers & Qt.ShiftModifier) { ax = ax || ay; ay = 0; pxx = pxx || py; py = 0; }
        var maxY = Math.max(0, doc.flick.contentHeight - doc.flick.height);
        var maxX = Math.max(0, doc.flick.contentWidth - doc.flick.width);
        var touchpad = ay === 0 && ax === 0 && (py !== 0 || pxx !== 0);
        if (touchpad) {
            yAnim.stop(); xAnim.stop();
            doc.flick.contentY = Math.max(0, Math.min(maxY, doc.flick.contentY - py * 1.4));
            doc.flick.contentX = Math.max(0, Math.min(maxX, doc.flick.contentX - pxx * 1.4));
            return;
        }
        if (ay !== 0) {
            var by = yAnim.running ? goalY : doc.flick.contentY;
            goalY = Math.max(0, Math.min(maxY, by - ay / 120 * ed.lineH * 3.5));
            yAnim.stop(); yAnim.from = doc.flick.contentY; yAnim.to = goalY; yAnim.start();
        }
        if (ax !== 0) {
            var bx = xAnim.running ? goalX : doc.flick.contentX;
            goalX = Math.max(0, Math.min(maxX, bx - ax / 120 * ed.charW * 12));
            xAnim.stop(); xAnim.from = doc.flick.contentX; xAnim.to = goalX; xAnim.start();
        }
    }
    NumberAnimation { id: yAnim; target: doc.flick; property: "contentY"; duration: 200; easing.type: Easing.OutCubic }
    NumberAnimation { id: xAnim; target: doc.flick; property: "contentX"; duration: 200; easing.type: Easing.OutCubic }
}
