import QtQuick
import "../appkit"

Rectangle {
    required property var gal
    anchors.fill: parent
    visible: gal.dlgOpen
    z: 95
    color: Qt.rgba(0, 0, 0, 0.45)
    MouseArea { anchors.fill: parent; onClicked: gal.dlgOpen = false }
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - gal.px(40), gal.px(400))
        height: dlgCol.height + gal.px(44)
        radius: gal.rc(gal.px(26))
        color: gal.bgPop
        MouseArea { anchors.fill: parent }
        Column {
            id: dlgCol
            x: gal.px(24); y: gal.px(22)
            width: parent.width - gal.px(48)
            spacing: gal.px(12)
            Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: "delete_forever"; size: gal.px(28); color: gal.cError }
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: gal.dlgTitle; font.family: gal.fontA; font.pixelSize: gal.px(18); font.weight: Font.Bold; color: gal.cOnSurface }
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: gal.dlgBody; font.family: gal.fontB; font.pixelSize: gal.px(13); color: gal.cOnSurfVar }
            Item { width: 1; height: gal.px(4) }
            Row {
                anchors.right: parent.right
                spacing: gal.px(8)
                PillBtn { label: gal.tx("Cancelar", "Cancel"); onClicked: gal.dlgOpen = false }
                PillBtn { label: gal.dlgOk; primary: true; danger: true; onClicked: { gal.dlgOpen = false; if (gal.dlgFn) gal.dlgFn(); } }
            }
        }
    }
}
