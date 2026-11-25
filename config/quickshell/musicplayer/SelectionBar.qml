import QtQuick

Rectangle {
    id: selBar
    required property var mp
    required property var mainArea
    anchors.top: mainArea.pageHead.bottom
    anchors.horizontalCenter: parent.horizontalCenter
    width: Math.min(parent.width - mp.px(32), selRow.implicitWidth + mp.px(24))
    height: mp.selCount > 1 ? mp.px(64) : 0
    opacity: mp.selCount > 1 ? 1 : 0
    visible: height > 1
    clip: true
    radius: mp.rc(mp.px(32))
    color: mp.m3High
    z: 5
    Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 160 } }
    Row {
        id: selRow
        anchors.centerIn: parent
        spacing: mp.px(4)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: mp.selCount + " " + mp.tx("seleccionadas", "selected") + "   "
            font.family: mp.fontB; font.pixelSize: mp.px(14); font.weight: Font.DemiBold
            color: mp.cPrimary
            leftPadding: mp.px(6)
        }
        IconBtn { mp: mainArea.mp; glyph: "play_arrow"; tip: mp.tx("Reproducir selección", "Play selection"); onClicked: mp.playPaths(mp.selPaths(), 0, "") }
        IconBtn { mp: mainArea.mp; glyph: "queue_play_next"; tip: mp.tx("Reproducir a continuación", "Play next"); onClicked: mp.playNext(mp.selPaths()) }
        IconBtn { mp: mainArea.mp; glyph: "add_to_queue"; tip: mp.tx("Añadir a la cola", "Add to queue"); onClicked: mp.addToQueue(mp.selPaths()) }
        IconBtn { mp: mainArea.mp; glyph: "playlist_add"; tip: mp.tx("Añadir a una lista", "Add to playlist"); onClicked: mp.addToDlg(mp.selPaths()) }
        IconBtn { mp: mainArea.mp; glyph: "edit"; tip: mp.tx("Editar etiquetas", "Edit tags"); onClicked: mp.openEditor(mp.selPaths(), "tags") }
        IconBtn { mp: mainArea.mp; glyph: "library_music"; tip: mp.tx("Crear álbum con la selección", "Create album from selection"); onClicked: mp.openEditor(mp.selPaths(), "album") }
        IconBtn {
            mp: mainArea.mp
            glyph: mp.view === "queue" ? "remove_circle" : mp.view === "playlist" ? "playlist_remove" : "hide_source"
            danger: true
            tip: mp.view === "queue" ? mp.tx("Quitar de la cola", "Remove from queue") : mp.view === "playlist" ? mp.tx("Quitar de la lista", "Remove from playlist") : mp.tx("Quitar de la biblioteca", "Remove from library")
            onClicked: mp.deleteKey()
        }
        IconBtn { mp: mainArea.mp; glyph: "close"; tip: mp.tx("Deseleccionar", "Clear selection"); onClicked: mp.clearSel() }
    }
}
