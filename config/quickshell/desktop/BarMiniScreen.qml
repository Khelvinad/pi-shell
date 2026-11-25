import QtQuick
import ".."
import "../ui"

// Small screen preview of all bars at their thickness and style; the edited one is highlighted
Rectangle {
    id: mini
    property string focusEdge: ""
    readonly property real unit: height / 1080
    implicitHeight: Math.round(width * 9 / 16)
    radius: m3.corner(10)
    color: desktopEditorMainMenu.cOff
    border.width: 1
    border.color: ga(desktopEditorMainMenu.cSub, 0.25)

    Repeater {
        model: globalState.barEdgeKeys
        Rectangle {
            required property string modelData
            readonly property bool vert: modelData === "left" || modelData === "right"
            readonly property bool focused: modelData === mini.focusEdge
            readonly property bool isl: barStyleOf(modelData) === "island"
            readonly property real t: Math.max(4, barSizeAt(modelData) * mini.unit * 1.6)
            readonly property real len: (vert ? mini.height : mini.width) * (isl ? 0.42 : 1) - (isl ? 0 : 8)
            visible: !globalState.barEdgeFree(modelData)
            width: vert ? t : len
            height: vert ? len : t
            x: vert ? (modelData === "left" ? 3 : mini.width - t - 3) : (mini.width - width) / 2
            y: vert ? (mini.height - height) / 2 : (modelData === "top" ? 3 : mini.height - t - 3)
            readonly property bool pills: barStyleOf(modelData) === "pills"
            readonly property color ink: focused ? desktopEditorMainMenu.cOn : ga(desktopEditorMainMenu.cSub, 0.6)
            radius: Math.min(width, height) / 2
            color: pills ? "transparent" : ink
            opacity: barAutoHideOf(modelData) ? 0.55 : 1
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
            // pills style: a few separate pills along the edge
            Repeater {
                model: parent.pills ? [0.08, 0.2, 0.5, 0.8, 0.92] : []
                Rectangle {
                    required property real modelData
                    readonly property Item bar: parent
                    readonly property real s: bar.vert ? bar.width : bar.height
                    width: s; height: s; radius: s / 2
                    x: bar.vert ? 0 : bar.width * modelData - s / 2
                    y: bar.vert ? bar.height * modelData - s / 2 : 0
                    color: bar.ink
                }
            }
        }
    }
}
