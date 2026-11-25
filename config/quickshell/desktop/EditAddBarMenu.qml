import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// "Add Bar" menu: one entry per free screen edge, plus a copy of the bar being edited
Rectangle {
    id: menu
    visible: false
    z: 50
    property Item anchorItem: null
    parent: desktopEditorContent
    function place() {
        if (!anchorItem) return;
        var p = anchorItem.mapToItem(desktopEditorContent, 0, anchorItem.height + 6);
        x = p.x; y = p.y;
    }
    onVisibleChanged: if (visible) place()
    width: 220
    height: menuCol.implicitHeight + 8
    radius: m3.corner(14)
    color: containerDark(pal.secondaryCont)
    border.width: 1
    border.color: ga(pal.colorOnSurfVar, 0.25)

    ColumnLayout {
        id: menuCol
        x: 4; y: 4
        width: parent.width - 8
        spacing: 0
        Repeater {
            model: globalState.barEdgeKeys.filter(function (e) { return globalState.barEdgeFree(e); })
            Rectangle {
                required property string modelData
                Layout.fillWidth: true
                Layout.preferredHeight: 36
                radius: m3.corner(10)
                color: itemMa.containsMouse ? ga(pal.primary, 0.14) : "transparent"
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 10
                    spacing: 8
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: ({ top: "", bottom: "", left: "", right: "" })[modelData]
                        font.family: "Material Symbols Rounded"; font.pixelSize: 17; color: pal.primary
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: barTitle(modelData)
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale)
                        color: pal.colorOnSurface
                    }
                }
                MouseArea {
                    id: itemMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { menu.visible = false; addExtraBar(modelData); }
                }
            }
        }
    }
}
