import QtQuick
import "../appkit"

Rectangle {
    required property var gal
    visible: gal.saveMenu
    z: 81
    anchors.right: parent.right; anchors.rightMargin: gal.px(14)
    y: gal.px(58)
    width: gal.px(240)
    height: smCol.height + gal.px(12)
    radius: gal.rc(gal.px(16))
    color: gal.bgPop
    border.width: 1; border.color: gal.lineCol
    Column {
        id: smCol
        x: gal.px(6); y: gal.px(6)
        width: parent.width - gal.px(12)
        Repeater {
            model: [
                { v: false, icon: "library_add", label: gal.tx("Guardar como copia", "Save as copy") },
                { v: true, icon: "save", label: gal.tx("Reemplazar original", "Replace original") }
            ]
            delegate: Rectangle {
                id: smi
                required property var modelData
                width: smCol.width; height: gal.px(42); radius: gal.rc(gal.px(10))
                color: smiHov.hovered ? gal.hovCol : "transparent"
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    x: gal.px(10); spacing: gal.px(12)
                    Glyph { anchors.verticalCenter: parent.verticalCenter; text: smi.modelData.icon; size: gal.px(19); color: gal.cPrimary }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: smi.modelData.label; font.family: gal.fontB; font.pixelSize: gal.px(13); color: gal.cOnSurface }
                }
                HoverHandler { id: smiHov; cursorShape: Qt.PointingHandCursor }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        gal.saveMenu = false;
                        if (gal.imgEdit) gal.ieSave(smi.modelData.v);
                        else if (gal.vidEdit) gal.veSave(smi.modelData.v);
                    }
                }
            }
        }
    }
}
