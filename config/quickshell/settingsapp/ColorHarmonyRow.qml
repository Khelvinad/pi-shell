import QtQuick
import QtQuick.Layouts
import "../ui"
import "../colorpick/ColorMath.js" as CM

// Colors derived from the wheel position; click one to load it in the editor
Flow {
    id: chr
    Layout.fillWidth: true
    spacing: 18
    Repeater {
        model: CM.harmonies(colorPalettes.hue, colorPalettes.sat, colorPalettes.val)
        delegate: Column {
            id: grp
            required property var modelData
            spacing: 6
            EText { text: tr(grp.modelData.key); role: "labelMedium"; color: m3.inkSurfaceVariant }
            Row {
                spacing: 6
                Repeater {
                    model: grp.modelData.colors
                    delegate: Rectangle {
                        required property string modelData
                        width: 40; height: 40; radius: m3.corner(14)
                        color: modelData
                        border.width: 1; border.color: m3.alpha(m3.outlineVariant, 0.7)
                        StateLayer { anchors.fill: parent; radius: parent.radius; color: CM.inkOn(parent.modelData); hovered: hMa.containsMouse; pressed: hMa.pressed }
                        MouseArea { id: hMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: colorPalettes.setHex(parent.modelData) }
                    }
                }
            }
        }
    }
}
