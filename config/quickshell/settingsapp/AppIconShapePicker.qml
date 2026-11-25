import QtQuick
import ".."
import "../ui"
import "../panels/IconShapes.js" as IconShapes

// Grid of the allowed app-icon tile shapes; `current` "" = the global shape (when allowGlobal)
Flow {
    id: sp
    property string current: "Circle"
    property bool allowGlobal: false
    property real cell: 44
    signal picked(string shape)
    spacing: 6

    Repeater {
        model: (sp.allowGlobal ? [""] : []).concat(IconShapes.shapes)
        Rectangle {
            required property string modelData
            readonly property bool sel: sp.current === modelData
            width: sp.cell; height: sp.cell
            radius: m3.corner(sp.cell * 0.3)
            color: sel ? m3.glassy(m3.secondaryContainer, 0.9) : (spMa.containsMouse ? m3.glassy(m3.surfaceContainerHighest, 0.7) : "transparent")
            border.width: sel ? 2 : 0; border.color: m3.primary
            MShape {
                visible: modelData !== ""
                anchors.centerIn: parent
                width: sp.cell * 0.66; height: width
                from: modelData || "Circle"; to: modelData || "Circle"; inset: 1.0
                fill: parent.sel ? m3.primary : m3.glassy(m3.inkSurfaceVariant, 0.75)
            }
            Text {
                visible: modelData === ""
                anchors.centerIn: parent
                text: "public"; font.family: "Material Symbols Rounded"; font.pixelSize: sp.cell * 0.5
                color: parent.sel ? m3.primary : m3.inkSurfaceVariant
            }
            MouseArea {
                id: spMa
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: sp.picked(modelData)
            }
        }
    }
}
