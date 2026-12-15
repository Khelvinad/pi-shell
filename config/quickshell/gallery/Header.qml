import QtQuick
import QtQuick.Layouts
import "../appkit"
import "../ui" as RcUi

Item {
    id: header
    property alias filterBtn: filterBtn
    required property var gal
    x: 0; y: 0
    width: parent.width
    height: gal.px(64)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: gal.px(16)
        anchors.rightMargin: gal.px(12)
        spacing: gal.px(10)

        IconBtn {
            visible: gal.page === "albums" && gal.album !== null
            glyph: "arrow_back"
            onClicked: { gal.clearSel(); gal.album = null; }
        }
        Column {
            Layout.fillWidth: true
            spacing: 0
            Text {
                width: parent.width
                text: gal.selecting ? (gal.selCount + " " + gal.tx("seleccionados", "selected"))
                      : (gal.page === "albums" && gal.album ? gal.album.title
                      : (gal.page === "albums" ? gal.tx("Álbumes", "Albums") : gal.tx("Fotos", "Photos")))
                font.family: gal.fontA; font.pixelSize: gal.px(22); font.weight: Font.Bold
                color: gal.cOnSurface
                elide: Text.ElideRight; RcUi.Marquee {}
            }
            Text {
                width: parent.width
                visible: text !== ""
                text: gal.scanning ? gal.tx("Buscando fotos y vídeos…", "Looking for photos and videos…")
                      : (gal.page === "photos" || gal.album ? gal.currentList.length + " " + gal.tx("elementos", "items")
                      : (gal.albums.length - 1) + " " + gal.tx("álbumes", "albums"))
                font.family: gal.fontB; font.pixelSize: gal.px(12)
                color: gal.cMuted
                elide: Text.ElideRight; RcUi.Marquee {}
            }
        }

        Rectangle {
            id: filterBtn
            visible: gal.page === "photos" && !gal.selecting
            Layout.preferredHeight: gal.px(36)
            Layout.preferredWidth: fbRow.width + gal.px(26)
            radius: gal.rc(gal.px(8))
            border.width: 1; border.color: gal.ga(gal.cMuted, gal.alloyLine * 0.55)
            color: fbHov.hovered || gal.filterMenu ? Qt.lighter(gal.trackCol, 1.6) : gal.trackCol
            Row {
                id: fbRow
                anchors.centerIn: parent
                spacing: 6
                Glyph { anchors.verticalCenter: parent.verticalCenter; size: gal.px(18); color: gal.cPrimary
                        text: gal.filter === "image" ? "image" : (gal.filter === "video" ? "movie" : "photo_library") }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: gal.filter === "image" ? gal.tx("Imágenes", "Images") : (gal.filter === "video" ? gal.tx("Vídeos", "Videos") : gal.tx("Todo", "All"))
                    font.family: gal.fontB; font.pixelSize: gal.px(13); font.weight: Font.Medium
                    color: gal.cOnSurface
                }
                Glyph { anchors.verticalCenter: parent.verticalCenter; size: gal.px(18); text: "expand_more" }
            }
            HoverHandler { id: fbHov; cursorShape: Qt.PointingHandCursor }
            MouseArea { anchors.fill: parent; onClicked: gal.filterMenu = !gal.filterMenu }
        }

        Row {
            visible: gal.selecting
            spacing: 2
            IconBtn { glyph: "select_all"; onClicked: gal.selectAll() }
            IconBtn { visible: gal.inTrash; glyph: "restore_from_trash"; onClicked: gal.restoreAct(gal.selItems()) }
            IconBtn { visible: gal.inTrash; glyph: "delete_forever"; danger: true; onClicked: gal.purgeAct(gal.selItems()) }
            IconBtn { visible: !gal.inTrash && gal.selCount === 1; glyph: "content_copy"; onClicked: { var s = gal.selItems(); if (s.length) gal.copyImage(s[0]); } }
            IconBtn { visible: !gal.inTrash; glyph: "delete"; danger: true; onClicked: gal.trashItemsAct(gal.selItems()) }
            IconBtn { glyph: "close"; onClicked: gal.clearSel() }
        }

        IconBtn {
            visible: gal.inTrash && !gal.selecting && gal.trashItems.length > 0
            glyph: "delete_sweep"; danger: true
            onClicked: gal.purgeAct(null)
        }
        IconBtn { visible: !gal.selecting; glyph: "zoom_out"; enabled: gal.zoom > 0; onClicked: gal.zoom = gal.zoom - 1 }
        IconBtn { visible: !gal.selecting; glyph: "zoom_in"; enabled: gal.zoom < 3; onClicked: gal.zoom = gal.zoom + 1 }
        IconBtn { visible: !gal.selecting; glyph: "refresh"; onClicked: gal.rescan()
                  RotationAnimation on rotation { running: gal.scanning; from: 0; to: 360; duration: 900; loops: Animation.Infinite } }
        IconBtn { visible: !gal.selecting; glyph: "create_new_folder"; onClicked: gal.foldersOpen = true }
    }
}
