import QtQuick
import QtQuick.Window

Item {
    id: ts
    property var mp: null
    property var options: []
    property var current
    signal picked(var value)
    height: mp.px(68)
    Seg {
        mp: ts.mp
        x: mp.px(16); y: mp.px(16)
        width: ts.width - mp.px(32)
        segHeight: mp.px(40)
        options: ts.options
        current: ts.current
        onPicked: (v) => ts.picked(v)
    }
}
