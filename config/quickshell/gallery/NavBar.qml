import QtQuick
import "../appkit"

Item {
    id: navBar
    required property var gal
    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
    height: gal.px(72)
    Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: gal.lineCol }
    Row {
        anchors.centerIn: parent
        spacing: gal.px(40)
        Repeater {
            model: [
                { v: "photos", icon: "photo_library", label: gal.tx("Fotos", "Photos") },
                { v: "albums", icon: "photo_album", label: gal.tx("Álbumes", "Albums") }
            ]
            delegate: Item {
                id: nb
                required property var modelData
                readonly property bool sel: gal.page === modelData.v
                width: gal.px(96); height: gal.px(56)
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: gal.px(4)
                    width: nb.sel ? gal.px(64) : gal.px(36); height: gal.px(32); radius: gal.rc(height / 2)
                    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                    color: nb.sel ? gal.ga(gal.cPrimary, 0.24) : (nbHov.hovered ? gal.hovCol : "transparent")
                    Glyph { anchors.centerIn: parent; text: nb.modelData.icon; size: gal.px(22); color: nb.sel ? gal.cPrimary : gal.cOnSurfVar }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    text: nb.modelData.label
                    font.family: gal.fontB; font.pixelSize: gal.px(12); font.weight: nb.sel ? Font.DemiBold : Font.Medium
                    color: nb.sel ? gal.cOnSurface : gal.cOnSurfVar
                }
                HoverHandler { id: nbHov; cursorShape: Qt.PointingHandCursor }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        gal.clearSel();
                        if (gal.page === nb.modelData.v) { if (nb.modelData.v === "albums") gal.album = null; gal.gridView.positionViewAtBeginning(); return; }
                        gal.page = nb.modelData.v;
                        if (nb.modelData.v === "albums") gal.album = null;
                    }
                }
            }
        }
    }
}
