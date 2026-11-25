import QtQuick
import QtQuick.Shapes
import "PwShapes.js" as PwShapes

// Hidden-password glyphs: one lockscreen shape per character, newest one larger; follows `count`
Item {
    id: psr
    property int count: 0
    property color color: m3.primary
    property real slot: 22
    property real restSize: 21
    property real activeSize: 30
    property bool alignLeft: false
    property var _state: ({ bag: [], last: -1 })
    implicitHeight: 30
    clip: true

    ListModel { id: psrModel }
    function _sync() {
        while (psrModel.count < count) psrModel.append({ shapeIdx: PwShapes.draw(_state) });
        while (psrModel.count > count) psrModel.remove(psrModel.count - 1);
    }
    onCountChanged: _sync()
    Component.onCompleted: _sync()

    Row {
        id: psrRow
        // centred (or left-aligned) until it overflows, then the newest shapes stay in view
        x: Math.min(psr.alignLeft ? 0 : (psr.width - width) / 2, psr.width - width)
        y: (psr.height - height) / 2
        spacing: 2
        Behavior on x { M3SpringAnim { token: "spatialFast" } }
        Repeater {
            model: psrModel
            Item {
                id: psrSlot
                required property int index
                required property int shapeIdx
                width: psr.slot; height: psr.slot
                readonly property bool isActive: index === psr.count - 1
                readonly property var def: PwShapes.defs[((shapeIdx % PwShapes.defs.length) + PwShapes.defs.length) % PwShapes.defs.length]
                readonly property real targetScale: ((isActive ? psr.activeSize : psr.restSize) / 100) * def.scaleAmt
                property real appear: 0
                NumberAnimation on appear { from: 0; to: 1; duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.springCurveFast }
                Shape {
                    anchors.centerIn: parent
                    width: 100; height: 100
                    rotation: psrSlot.def.rot
                    scale: psrSlot.targetScale * psrSlot.appear
                    antialiasing: true
                    layer.enabled: true
                    layer.samples: 4
                    layer.smooth: true
                    ShapePath {
                        strokeWidth: -1
                        strokeColor: "transparent"
                        fillColor: psr.color
                        PathSvg { path: psrSlot.def.path }
                    }
                }
            }
        }
    }
}
