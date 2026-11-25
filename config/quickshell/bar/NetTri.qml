import QtQuick
import QtQuick.Shapes

// Small filled up/down triangle for network activity, drawn by us so it stays crisp at 4–7 px
Shape {
    id: tri
    property bool up: true
    property color fill: "white"
    implicitWidth: 7; implicitHeight: 5
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: 0; strokeColor: "transparent"
        fillColor: tri.fill
        startX: 0; startY: tri.up ? tri.height : 0
        PathLine { x: tri.width; y: tri.up ? tri.height : 0 }
        PathLine { x: tri.width / 2; y: tri.up ? 0 : tri.height }
        PathLine { x: 0; y: tri.up ? tri.height : 0 }
    }
}
