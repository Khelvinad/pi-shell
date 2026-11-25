import QtQuick
import ".."

// Alignment guides drawn while a desktop widget is moved or resized
Item {
    id: snapGuides
    property real k: 1
    Repeater {
        model: desktopWidgetLayer.placement.guides
        Rectangle {
            required property var modelData
            readonly property bool vertical: Math.abs(modelData.x1 - modelData.x2) < 0.5
            readonly property bool soft: modelData.kind === "area" || modelData.kind === "center"
            x: Math.min(modelData.x1, modelData.x2) * snapGuides.k - (vertical ? 1 : 0)
            y: Math.min(modelData.y1, modelData.y2) * snapGuides.k - (vertical ? 0 : 1)
            width: vertical ? 2 : Math.max(2, Math.abs(modelData.x2 - modelData.x1) * snapGuides.k)
            height: vertical ? Math.max(2, Math.abs(modelData.y2 - modelData.y1) * snapGuides.k) : 2
            radius: 1
            color: modelData.kind === "equal" ? pal.error : (soft ? ga(pal.primary, 0.55) : pal.primary)
        }
    }
}
