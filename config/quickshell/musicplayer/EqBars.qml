import QtQuick
import QtQuick.Window

Row {
    id: eq
    property var mp: null
    property bool live: true
    spacing: 2
    Repeater {
        model: 3
        delegate: Rectangle {
            id: bar
            required property int index
            width: mp.px(3)
            radius: mp.rc(width / 2)
            anchors.bottom: parent.bottom
            color: mp.cPrimary
            property real h: 0.35
            height: mp.px(14) * h
            SequentialAnimation on h {
                running: eq.live && eq.visible
                loops: Animation.Infinite
                NumberAnimation { to: 1.0; duration: 260 + bar.index * 90; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.3; duration: 300 + bar.index * 70; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.7; duration: 240 + bar.index * 60; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.35; duration: 280; easing.type: Easing.InOutSine }
            }
        }
    }
    height: mp.px(14)
}
