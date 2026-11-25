import QtQuick
import "../ui" as RcUi

Item {
    id: edFoot
    required property var mp
    required property var edLayer
    anchors.bottom: parent.bottom
    anchors.bottomMargin: mp.px(18)
    x: mp.px(22)
    width: parent.width - mp.px(44)
    height: mp.px(40)
    Text {
        anchors.left: parent.left
        anchors.right: edBtns.left
        anchors.rightMargin: mp.px(12)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight; RcUi.Marquee {}
        text: !mp.edInfo ? "" : mp.edMulti ? mp.songsLabel(mp.edPaths.length)
            : [mp.edInfo.format, mp.edInfo.bitrate ? mp.edInfo.bitrate + " kbps" : "", mp.fmtTime(mp.edInfo.duration), mp.fmtSize(mp.edInfo.size)].filter(Boolean).join("  ·  ")
              + (mp.edInfo.writable ? "" : "  ·  " + mp.tx("solo lectura", "read-only"))
        font.family: mp.fontB; font.pixelSize: mp.px(12)
        color: mp.edInfo && !mp.edInfo.writable ? mp.cError : mp.cMuted
    }
    Row {
        id: edBtns
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: mp.px(8)
        PillBtn { mp: edLayer.mp; label: mp.tx("Cancelar", "Cancel"); enabled: !mp.edSaving; onClicked: mp.edOpen = false }
        PillBtn {
            mp: edLayer.mp
            glyph: mp.edSaving ? "hourglass_top" : "save"
            label: mp.edSaving ? mp.tx("Guardando…", "Saving…") : mp.tx("Guardar en el archivo", "Save to file")
            primary: true
            enabled: !mp.edSaving && !mp.edLoading
            onClicked: mp.edSave()
        }
    }
}
