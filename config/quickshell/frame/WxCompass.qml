import QtQuick
import ".."
import "../ui"

// Wind compass: ring with N mark; the arrow points where the wind blows TO and swings in on entry
Item {
    id: cmp
    property real deg: 0            // direction the wind comes from
    property real enter: 1
    readonly property real s: Math.min(width, height)
    Spring { id: cmpRot; token: "spatialSlow"; target: cmp.deg + 180 - (1 - cmp.enter) * 200 }

    Rectangle {
        anchors.centerIn: parent
        width: cmp.s; height: cmp.s; radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: m3.outlineVariant
    }
    Repeater {
        model: 4
        Rectangle {
            required property int index
            width: 2; height: index === 0 ? 7 : 4; radius: 1
            color: index === 0 ? m3.primary : m3.outline
            x: cmp.width / 2 - 1
            y: cmp.height / 2 - cmp.s / 2 + 3
            transform: Rotation { origin.x: 1; origin.y: cmp.s / 2 - 3; angle: index * 90 }
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: cmp.height / 2 - cmp.s / 2 + 9
        text: "N"
        font.family: globalState.fontSecondary; font.pixelSize: 9; font.weight: Font.Bold
        color: m3.primary
        visible: cmp.s >= 52
    }
    EIcon {
        anchors.centerIn: parent
        name: ""
        size: Math.round(cmp.s * 0.5)
        color: m3.primary
        rotation: cmpRot.value
    }
}
