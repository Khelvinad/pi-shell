import QtQuick
import QtQuick.Shapes
import "../ui"

Rectangle {
    property string glyph: ""
    property real glyphScale: 0.6
    property color glyphColor: pal.surfaceLowest
    radius: m3.cPanel(width / 2)
    color: pal.primary
    Behavior on color { M3ColorAnim {} }
    // filled path, not Text: see AppIcon (outline instances need WindingFill)
    Shape {
        id: iaSym
        TextMetrics { id: iaSymTm; text: iaSym.parent.glyph; font.family: "Material Symbols Rounded"; font.pixelSize: iaSym.px }
        readonly property int px: Math.max(8, Math.round(parent.width * parent.glyphScale))
        anchors.centerIn: parent
        width: px; height: px
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: iaSym.parent.glyphColor
            strokeColor: "transparent"
            fillRule: ShapePath.WindingFill
            PathText {
                y: iaSym.px + iaSymTm.tightBoundingRect.y      // PathText tops the glyph at y: baseline at the em bottom like Text
                text: iaSym.parent.glyph
                font.family: "Material Symbols Rounded"
                font.pixelSize: iaSym.px
                font.variableAxes: ({ "FILL": (typeof globalState !== "undefined" && globalState.appIconStyle === "fill") ? 1 : 0 })
            }
        }
    }
}
