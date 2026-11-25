import QtQuick
import ".."
import "../ui"

// Monitor detail tile: icon + title, big value, optional sub line and a spring-filled bar (frac < 0 hides it)
Rectangle {
    id: mt
    property string icon: ""
    property string title: ""
    property string value: "—"
    property string sub: ""
    property real frac: -1
    property color tint: m3.primary
    property real enter: 1
    radius: m3.cWidget(18)
    color: m3.cardTile
    opacity: enter
    scale: 0.9 + 0.1 * enter
    StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: mtHover.hovered }
    HoverHandler { id: mtHover }

    Row {
        id: mtHead
        x: 12; y: 10
        spacing: 5
        EIcon { anchors.verticalCenter: parent.verticalCenter; name: mt.icon; size: 15; color: mt.tint }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, mt.width - 44)
            text: mt.title
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
            color: m3.inkSurfaceVariant
            elide: Text.ElideRight; Marquee {}
        }
    }
    Column {
        x: 12; width: mt.width - 24
        y: mtHead.y + mtHead.height + 4
        Text {
            width: Math.min(implicitWidth, parent.width)
            text: mt.value
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(15 * globalState.fontScale); font.weight: Font.Bold
            color: m3.inkSurface
            elide: Text.ElideRight; Marquee {}
        }
        Text {
            visible: mt.sub !== ""
            width: Math.min(implicitWidth, parent.width)
            text: mt.sub
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
            color: m3.inkSurfaceVariant
            elide: Text.ElideRight; Marquee {}
        }
    }
    Rectangle {
        visible: mt.frac >= 0
        x: 12; width: mt.width - 24
        y: mt.height - 18
        height: 6; radius: 3
        color: m3.cardTileHi
        Rectangle {
            height: parent.height; radius: 3
            width: Math.max(height, parent.width * Math.max(0, Math.min(1, mt.frac)) * mt.enter)
            Behavior on width { M3SpringAnim { token: "spatialDefault" } }
            color: mt.tint
        }
    }
}
