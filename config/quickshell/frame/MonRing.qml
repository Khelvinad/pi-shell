import QtQuick
import ".."
import "../ui"

// Wavy ring with an icon in the middle, sized to the smaller side of its box (monitor gauges)
Item {
    id: mr
    property real value: 0          // 0..1
    property color tint: m3.primary
    property string icon: ""
    readonly property real s: Math.min(width, height)
    EWavyCircular {
        width: mr.s; height: mr.s
        x: (mr.width - mr.s) / 2; y: (mr.height - mr.s) / 2
        value: Math.max(0, Math.min(1, mr.value))
        active: mr.tint
        track: m3.cardTileHi
        EIcon {
            anchors.centerIn: parent
            name: mr.icon
            size: Math.round(parent.width * 0.34)
            color: mr.tint
        }
    }
}
