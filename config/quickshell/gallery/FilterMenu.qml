import QtQuick
import "../appkit"

Rectangle {
    required property var gal
    visible: gal.filterMenu
    z: 41
    readonly property point anchorPt: gal.filterBtn.mapToItem(gal.rootBg, 0, gal.filterBtn.height + gal.px(6))
    x: Math.min(gal.rootBg.width - width - gal.px(8), anchorPt.x)
    y: anchorPt.y
    width: gal.px(210)
    height: fmCol.height + gal.px(12)
    radius: gal.rc(gal.px(16))
    color: gal.bgPop
    border.width: 1; border.color: gal.lineCol
    Column {
        id: fmCol
        x: gal.px(6); y: gal.px(6)
        width: parent.width - gal.px(12)
        Repeater {
            model: [
                { v: "all", icon: "photo_library", label: gal.tx("Imágenes y vídeos", "Photos and videos") },
                { v: "image", icon: "image", label: gal.tx("Solo imágenes", "Images only") },
                { v: "video", icon: "movie", label: gal.tx("Solo vídeos", "Videos only") }
            ]
            delegate: Rectangle {
                id: fmi
                required property var modelData
                width: fmCol.width; height: gal.px(40); radius: gal.rc(gal.px(10))
                color: fmiHov.hovered ? gal.hovCol : "transparent"
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    x: gal.px(10); spacing: gal.px(12)
                    Glyph { anchors.verticalCenter: parent.verticalCenter; text: fmi.modelData.icon; size: gal.px(19); color: gal.filter === fmi.modelData.v ? gal.cPrimary : gal.cOnSurfVar }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: fmi.modelData.label
                        font.family: gal.fontB; font.pixelSize: gal.px(13)
                        font.weight: gal.filter === fmi.modelData.v ? Font.DemiBold : Font.Normal
                        color: gal.filter === fmi.modelData.v ? gal.cPrimary : gal.cOnSurface
                    }
                }
                Glyph { anchors.right: parent.right; anchors.rightMargin: gal.px(10); anchors.verticalCenter: parent.verticalCenter
                        visible: gal.filter === fmi.modelData.v; text: "check"; size: gal.px(18); color: gal.cPrimary }
                HoverHandler { id: fmiHov; cursorShape: Qt.PointingHandCursor }
                MouseArea { anchors.fill: parent; onClicked: { gal.filter = fmi.modelData.v; gal.filterMenu = false; gal.gridView.positionViewAtBeginning(); } }
            }
        }
    }
}
