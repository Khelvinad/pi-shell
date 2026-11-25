import QtQuick
import "../ui" as RcUi

Item {
    id: foot
    required property var ls
    anchors.bottom: parent.bottom
    x: ls.px(20); width: parent.width - ls.px(40)
    height: ls.footH
    Row {
        id: footLeft
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: ls.px(10)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: ls.tx("Guardar letra en", "Save lyrics to")
            font.family: ls.fB; font.pixelSize: ls.px(11.5); color: ls.cVar
        }
        MiniSeg {
            anchors.verticalCenter: parent.verticalCenter
            current: ls.target
            options: [
                { value: "tag", label: ls.tx("Archivo", "File"), tip: ls.tx("Integrada en la canción (etiqueta de letra). Si hay un .lrc al lado, se borra para que no quede desfasado", "Embedded in the song (lyrics tag). A .lrc next to it is deleted so it doesn't stay out of sync") },
                { value: "lrc", label: ".lrc", tip: ls.tx("Archivo .lrc al lado de la canción (quita la letra integrada para que no lo tape)", ".lrc file next to the song (clears the embedded lyrics so they don't override it)") },
                { value: "both", label: ls.tx("Ambos", "Both"), tip: ls.tx("Integrada y .lrc", "Embedded and .lrc") }
            ]
            onPicked: (v) => ls.target = v
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: ls.px(6)
            visible: ls.audioCut
            Sw { anchors.verticalCenter: parent.verticalCenter; checked: ls.backup; onToggled: ls.backup = !ls.backup }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: ls.tx("Copia del original (.bak)", "Backup original (.bak)")
                font.family: ls.fB; font.pixelSize: ls.px(11.5); color: ls.cVar
            }
        }
    }
    Text {
        anchors.left: footLeft.right; anchors.leftMargin: ls.px(14)
        anchors.right: footBtns.left; anchors.rightMargin: ls.px(12)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight; RcUi.Marquee {}
        text: ls.cutLines > 0 ? "⚠ " + ls.cutLines + ls.tx(" líneas caen en partes quitadas y se borrarán", " lines fall in removed parts and will be dropped")
            : ls.info && ls.info.writable === false ? ls.tx("Solo lectura", "Read-only")
            : ls.audioCut ? ls.tx("El audio se reescribirá recortado y la letra se ajustará sola", "The audio will be rewritten trimmed and the lyrics will follow")
            : ""
        font.family: ls.fB; font.pixelSize: ls.px(11)
        color: ls.cutLines > 0 || (ls.info && ls.info.writable === false) ? ls.cErr : ls.cMuted
    }
    Row {
        id: footBtns
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: ls.px(8)
        Pill { label: ls.dirty ? ls.tx("Descartar", "Discard") : ls.tx("Cerrar", "Close"); enabled: !ls.saving; onClicked: ls.requestClose() }
        Pill {
            glyph: ls.saving ? "hourglass_top" : "save"
            label: ls.saving ? ls.tx("Guardando…", "Saving…") : ls.tx("Guardar", "Save")
            primary: true
            enabled: !ls.saving && !ls.loading && (ls.dirty || ls.target === "both" && !(ls.hasTag && ls.hasLrc) || ls.target === "lrc" && !ls.hasLrc || ls.target === "tag" && !ls.hasTag && ls.blocks.length > 0)
            tip: "Ctrl+S"
            onClicked: ls.save()
        }
    }
}
