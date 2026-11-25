import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Item {
    id: edInfoTab
    required property var mp
    required property var edLayer
    anchors.top: edLayer.edHead.bottom; anchors.topMargin: mp.px(16)
    anchors.bottom: edLayer.edFoot.top; anchors.bottomMargin: mp.px(8)
    x: mp.px(22)
    width: parent.width - mp.px(44)
    visible: mp.edTab === "info" || mp.edMulti

    Column {
        id: edCoverCol
        width: Math.min(mp.px(240), parent.width * 0.34)
        spacing: mp.px(10)
        Rectangle {
            id: edCoverBox
            width: parent.width
            height: width
            radius: mp.rc(mp.px(24))
            color: mp.ga(mp.cPrimary, 0.10)
            border.width: edCoverDrop.containsDrag ? 2 : 0
            border.color: mp.cPrimary
            Cover {
                mp: edLayer.mp
                anchors.fill: parent
                r: mp.px(24)
                res: 512
                src: mp.edCoverShown
                glyph: mp.edCoverMixed ? "photo_library" : "image"
            }
            Rectangle {
                anchors.fill: parent
                radius: mp.rc(mp.px(24))
                color: Qt.rgba(0, 0, 0, 0.45)
                opacity: edCoverHov.hovered || edCoverDrop.containsDrag ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 150 } }
                Column {
                    anchors.centerIn: parent
                    spacing: mp.px(6)
                    Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: edCoverDrop.containsDrag ? "download" : "add_photo_alternate"; size: mp.px(34); color: "white" }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: edCoverDrop.containsDrag ? mp.tx("Suelta la imagen", "Drop the image") : mp.tx("Cambiar carátula", "Change cover")
                        font.family: mp.fontB; font.pixelSize: mp.px(14); font.weight: Font.DemiBold; color: "white"
                    }
                }
            }
            Rectangle {
                visible: mp.edCoverMode !== "keep" || mp.edCoverMixed
                anchors.left: parent.left; anchors.top: parent.top; anchors.margins: mp.px(10)
                width: edCoverTag.implicitWidth + mp.px(14); height: mp.px(22); radius: mp.rc(mp.px(11))
                color: mp.cPrimary
                Text {
                    id: edCoverTag
                    anchors.centerIn: parent
                    text: mp.edCoverMode === "set" ? mp.tx("Nueva", "New") : mp.edCoverMode === "remove" ? mp.tx("Se quitará", "Will be removed") : mp.tx("Varias", "Mixed")
                    font.family: mp.fontB; font.pixelSize: mp.px(11); font.weight: Font.DemiBold; color: mp.cOnPrimary
                }
            }
            HoverHandler { id: edCoverHov; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: mp.edPickCover() }
            DropArea {
                id: edCoverDrop
                anchors.fill: parent
                onEntered: (drag) => {
                    var ok = false;
                    if (drag.hasUrls) for (var i = 0; i < drag.urls.length; i++) if (mp.isImage(mp.urlToPath(drag.urls[i]))) ok = true;
                    drag.accepted = ok;
                }
                onDropped: (drop) => {
                    for (var i = 0; i < drop.urls.length; i++) {
                        var p = mp.urlToPath(drop.urls[i]);
                        if (mp.isImage(p)) { mp.edSetCover(p); drop.accept(Qt.CopyAction); return; }
                    }
                }
            }
        }
        Flow {
            width: parent.width
            spacing: mp.px(6)
            PillBtn { mp: edLayer.mp; glyph: "image"; label: mp.tx("Elegir…", "Choose…"); onClicked: mp.edPickCover() }
            PillBtn {
                mp: edLayer.mp
                glyph: "hide_image"; label: mp.tx("Quitar", "Remove"); danger: true
                visible: mp.edCoverShown !== "" || mp.edCoverMixed
                onClicked: mp.edRemoveCover()
            }
            PillBtn {
                mp: edLayer.mp
                glyph: "folder_special"; label: mp.tx("Usar la de la carpeta", "Use folder image")
                visible: mp.edFolderArt !== "" && mp.edCoverShown !== mp.edFolderArt
                onClicked: mp.edSetCover(mp.edFolderArt)
            }
            PillBtn {
                mp: edLayer.mp
                glyph: "undo"; label: mp.tx("Deshacer", "Undo")
                visible: mp.edCoverMode !== "keep"
                onClicked: mp.edResetCover()
            }
        }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: mp.tx("Arrastra una imagen sobre la carátula o haz clic para elegirla. Se guarda dentro del archivo de audio.", "Drag an image onto the cover or click to pick one. It's stored inside the audio file.")
            font.family: mp.fontB; font.pixelSize: mp.px(11); color: mp.cMuted
        }
    }

    Flickable {
        RcUi.RoundClip { target: edFieldsFlick }
        id: edFieldsFlick
        anchors.left: edCoverCol.right; anchors.leftMargin: mp.px(22)
        anchors.right: parent.right
        height: parent.height
        clip: true
        interactive: false
        contentHeight: edGrid.height + mp.px(8)
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: AppScrollBar {}
        GridLayout {
            id: edGrid
            width: edFieldsFlick.width - mp.px(10)
            columns: 2
            columnSpacing: mp.px(12)
            rowSpacing: mp.px(10)
            EdField { mp: edLayer.mp; key: "title"; label: mp.tx("Título", "Title"); Layout.columnSpan: 2; Layout.fillWidth: true; visible: !mp.edMulti }
            EdField { mp: edLayer.mp; key: "artist"; label: mp.tx("Artista", "Artist"); Layout.columnSpan: 2; Layout.fillWidth: true }
            EdField { mp: edLayer.mp; key: "album"; label: mp.tx("Álbum", "Album"); Layout.columnSpan: 2; Layout.fillWidth: true }
            EdField { mp: edLayer.mp; key: "albumartist"; label: mp.tx("Artista del álbum", "Album artist"); Layout.fillWidth: true }
            EdField { mp: edLayer.mp; key: "genre"; label: mp.tx("Género", "Genre"); Layout.fillWidth: true }
            EdField { mp: edLayer.mp; key: "year"; label: mp.tx("Año", "Year"); Layout.fillWidth: true; numeric: true }
            EdField { mp: edLayer.mp; key: "composer"; label: mp.tx("Compositor", "Composer"); Layout.fillWidth: true }
            EdField { mp: edLayer.mp; key: "track"; label: mp.tx("Nº de pista", "Track no."); Layout.fillWidth: true; numeric: true; visible: !mp.edMulti }
            EdField { mp: edLayer.mp; key: "tracktotal"; label: mp.tx("Total de pistas", "Total tracks"); Layout.fillWidth: true; numeric: true; visible: !mp.edMulti }
            EdField { mp: edLayer.mp; key: "disc"; label: mp.tx("Disco", "Disc"); Layout.fillWidth: true; numeric: true }
            EdField { mp: edLayer.mp; key: "disctotal"; label: mp.tx("Total de discos", "Total discs"); Layout.fillWidth: true; numeric: true }
            EdField { mp: edLayer.mp; key: "comment"; label: mp.tx("Comentario", "Comment"); Layout.columnSpan: 2; Layout.fillWidth: true; visible: !mp.edMulti }
            Rectangle {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                visible: mp.edMulti
                Layout.preferredHeight: mp.px(52)
                radius: mp.rc(mp.px(16))
                color: mp.bgField
                Text {
                    anchors.left: parent.left; anchors.leftMargin: mp.px(14)
                    anchors.right: edNumSw.left; anchors.rightMargin: mp.px(10)
                    anchors.verticalCenter: parent.verticalCenter
                    wrapMode: Text.WordWrap
                    text: mp.tx("Numerar las pistas en el orden actual (1 – ", "Number tracks in the current order (1 – ") + mp.edPaths.length + ")"
                    font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cOnSurface
                }
                Toggle { mp: edLayer.mp; id: edNumSw; anchors.right: parent.right; anchors.rightMargin: mp.px(12); anchors.verticalCenter: parent.verticalCenter; checked: mp.edNumber; onToggled: mp.edNumber = !mp.edNumber }
            }
        }
    }
    WheelCatcher { flick: edFieldsFlick }
}
