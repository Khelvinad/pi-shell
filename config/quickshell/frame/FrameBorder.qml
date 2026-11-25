import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import ".."

// Border outside the silhouette: only the outer half of the stroke may show
Item {
    id: frameBorder
    readonly property real thick: globalState.panelBorderW
    readonly property bool on: thick > 0
    readonly property bool masked: on && currentFrameOpacity() < 1
    visible: on
    width:  unifiedFrame.barVertical ? parent.height : parent.width
    height: unifiedFrame.barVertical ? parent.width  : parent.height
    transform: Matrix4x4 { matrix: unifiedFrame.frameMatrix }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        layer.enabled: frameBorder.masked
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            maskEnabled: true
            maskInverted: true
            maskSource: fbMask
            maskThresholdMin: 0.5
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: globalState.panelBorderColor
            strokeWidth: frameBorder.thick * 2
            capStyle: ShapePath.FlatCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: frameBorder.on ? unifiedFrame.borderPathSvg(false) : "" }
        }
    }
    Shape {
        id: fbMask
        anchors.fill: parent
        visible: false
        layer.enabled: frameBorder.masked
        ShapePath {
            fillColor: "black"
            fillRule: ShapePath.OddEvenFill
            strokeColor: "transparent"
            PathSvg { path: frameBorder.masked ? unifiedFrame.shadowPathSvg(false) : "" }
        }
    }
}
