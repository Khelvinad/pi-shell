import QtQuick

// Horizontal slider over a black-to-color gradient (brightness of the wheel color)
Item {
    id: ts
    property real value: 1
    property color toColor: "white"
    signal moved(real v)
    implicitHeight: 32

    function set(x) { moved(Math.max(0, Math.min(1, (x - height / 2) / Math.max(1, width - height)))); }

    Rectangle {
        anchors.fill: parent
        radius: m3.corner(height / 2)
        border.width: 1; border.color: m3.outlineVariant
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "black" }
            GradientStop { position: 1; color: ts.toColor }
        }
    }
    Rectangle {
        x: ts.value * (ts.width - ts.height) + 2
        y: 2
        width: ts.height - 4; height: width; radius: m3.corner(width / 2)
        color: Qt.rgba(ts.toColor.r * ts.value, ts.toColor.g * ts.value, ts.toColor.b * ts.value, 1)
        border.width: 3; border.color: "white"
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: (m) => ts.set(m.x)
        onPositionChanged: (m) => { if (pressed) ts.set(m.x); }
    }
}
