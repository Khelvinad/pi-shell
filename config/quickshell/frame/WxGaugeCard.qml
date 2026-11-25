import QtQuick
import ".."
import "../ui"

// Small metric card for the weather "Today" page: title, a visual (default children, centred), value + sub
Rectangle {
    id: gaugeCard
    property string title: ""
    property string value: "—"
    property string sub: ""
    property real enter: 1          // staggered entrance 0→1
    default property alias visual: gcVisual.data
    radius: m3.cWidget(22)
    color: m3.cardTile
    opacity: enter
    scale: 0.88 + 0.12 * enter
    transform: Translate { y: (1 - gaugeCard.enter) * 16 }

    StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: gcHover.hovered }
    HoverHandler { id: gcHover }

    Text {
        id: gcTitle
        x: 12; y: 10
        width: Math.min(implicitWidth, gaugeCard.width - 24)
        text: gaugeCard.title
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
        color: m3.inkSurfaceVariant
        elide: Text.ElideRight; Marquee {}
    }
    Item {
        id: gcVisual
        x: 8; width: gaugeCard.width - 16
        y: gcTitle.y + gcTitle.height + 4
        height: gcText.y - y - 4
    }
    Column {
        id: gcText
        x: 12; width: gaugeCard.width - 24
        y: gaugeCard.height - height - 10
        Text {
            width: Math.min(implicitWidth, parent.width)
            text: gaugeCard.value
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(15 * globalState.fontScale); font.weight: Font.Bold
            color: m3.inkSurface
            elide: Text.ElideRight; Marquee {}
        }
        Text {
            visible: gaugeCard.sub !== ""
            width: Math.min(implicitWidth, parent.width)
            text: gaugeCard.sub
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
            color: m3.inkSurfaceVariant
            elide: Text.ElideRight; Marquee {}
        }
    }
}
