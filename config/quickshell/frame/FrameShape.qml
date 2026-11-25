import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"

// Frame silhouette: bars on every edge, island notch and bulge (path from FramePath.js)
Shape {
    id: frameShape
    width:  unifiedFrame.barVertical ? parent.height : parent.width
    height: unifiedFrame.barVertical ? parent.width  : parent.height
    transform: Matrix4x4 { matrix: unifiedFrame.frameMatrix }
    opacity: currentFrameOpacity()
    Behavior on opacity { M3NumberAnim {} }

    ShapePath {
        fillColor: pal.surface
        fillRule: ShapePath.OddEvenFill
        strokeColor: "transparent"
        PathSvg { path: unifiedFrame.shadowPathSvg(false) }
    }
}
