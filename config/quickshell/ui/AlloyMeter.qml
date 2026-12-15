import QtQuick

// Lightweight segmented meter. No timers, canvases, or system dependencies.
Item {
    id: meter
    property real fraction: 0
    property color activeColor: "#b8d3df"
    property color inactiveColor: "#3d4c57"
    property real gap: 2
    readonly property int segments: Math.max(1, Math.min(48, Math.floor(width / 6)))
    readonly property real unit: width / segments
    implicitHeight: 18
    Repeater {
        model: meter.segments
        Rectangle {
            required property int index
            x: index * meter.unit
            width: Math.max(0, meter.unit - meter.gap)
            height: meter.height * (index % 5 === 0 ? 1 : 0.72)
            anchors.verticalCenter: parent.verticalCenter
            radius: Math.min(1, width / 2)
            color: (index + 0.5) / meter.segments <= Math.max(0, Math.min(1, meter.fraction)) ? meter.activeColor : meter.inactiveColor
        }
    }
}
