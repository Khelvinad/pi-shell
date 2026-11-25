import QtQuick
import ".."

// Thickness of the bar on each screen edge, in editor-window pixels, so editor panels keep clear of the bars
Item {
    id: barEdgeSizes
    anchors.fill: parent
    readonly property real k: unifiedFrame.zoomK
    readonly property real sTop:    unifiedFrame.barEdges.edgeSize("top") * k
    readonly property real sBottom: unifiedFrame.barEdges.edgeSize("bottom") * k
    readonly property real sLeft:   unifiedFrame.barEdges.edgeSize("left") * k
    readonly property real sRight:  unifiedFrame.barEdges.edgeSize("right") * k
}
