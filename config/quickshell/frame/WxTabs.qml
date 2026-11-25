import QtQuick
import ".."
import "../ui"

// M3E tab group: the selected tab grows into a labelled pill, the others shrink to icons (springs)
Item {
    id: tabs
    property var model: []          // [{ icon, label }]
    property int current: 0
    signal pick(int index)
    implicitHeight: 40
    readonly property real gap: 4
    property real iconW: model.length > 4 ? 40 : 46
    readonly property real selW: Math.max(iconW, width - (model.length - 1) * (iconW + gap))

    Row {
        spacing: tabs.gap
        Repeater {
            model: tabs.model
            Rectangle {
                id: tab
                required property var modelData
                required property int index
                readonly property bool sel: index === tabs.current
                Spring { id: tabW; token: "spatialFast"; target: tab.sel ? tabs.selW : tabs.iconW }
                Spring { id: tabR; token: "spatialFast"; target: tab.sel ? tabs.height / 2 : m3.cCtl(14) }
                Spring { id: tabP; token: "spatialFast"; target: tabMa.pressed ? 0.92 : 1 }
                Spring { id: tabL; token: "spatialFast"; target: tab.sel ? tabMeasure.implicitWidth : 0 }
                Text { id: tabMeasure; visible: false; text: tab.modelData.label; font: tabLabel.font }
                width: tabW.value
                height: tabs.height
                radius: Math.min(height / 2, tabR.value)
                scale: tabP.value
                color: sel ? m3.primary : m3.cardTileHi
                Behavior on color { M3ColorAnim { ms: m3.durFast } }
                clip: true

                StateLayer {
                    anchors.fill: parent
                    radius: parent.radius
                    color: tab.sel ? m3.inkPrimary : m3.inkSurface
                    hovered: tabMa.containsMouse; pressed: tabMa.pressed
                }
                Row {
                    anchors.centerIn: parent
                    spacing: tabL.value > 1 ? 6 : 0
                    EIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: tab.modelData.icon
                        size: 20
                        color: tab.sel ? m3.inkPrimary : m3.inkSurfaceVariant
                        Behavior on color { M3ColorAnim { ms: m3.durFast } }
                    }
                    Text {
                        id: tabLabel
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, Math.min(tabL.value, tab.width - 46))
                        clip: true
                        opacity: tab.sel ? 1 : 0
                        Behavior on opacity { M3NumberAnim { duration: m3.durFast } }
                        text: tab.modelData.label
                        font.family: globalState.fontPrimary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Bold
                        color: m3.inkPrimary
                        elide: Text.ElideRight
                    }
                }
                MouseArea {
                    id: tabMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: tabs.pick(tab.index)
                    onWheel: (w) => w.accepted = false
                }
            }
        }
    }
}
