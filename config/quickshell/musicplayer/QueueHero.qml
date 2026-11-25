import QtQuick
import "../ui" as RcUi

Item {
    id: queueHeroRoot
    required property var mp
    width: parent ? parent.width : 0
    height: mp.px(62)
    Column {
        anchors.left: parent.left
        anchors.leftMargin: mp.px(24)
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: qhBtns.left
        anchors.rightMargin: mp.px(12)
        Text {
            width: parent.width
            elide: Text.ElideRight; RcUi.Marquee {}
            text: mp.queue.length ? (mp.queueLabel ? mp.tx("Reproduciendo desde «", "Playing from “") + mp.queueLabel + mp.tx("»", "”") : mp.tx("Reproduciendo", "Now playing"))
                                  : mp.tx("Nada en cola", "Nothing queued")
            font.family: mp.fontB; font.pixelSize: mp.px(14); font.weight: Font.Medium
            color: mp.cOnSurface
        }
        Text {
            visible: mp.queue.length > 0
            text: mp.songsLabel(mp.queue.length) + "  ·  " + mp.fmtLong(mp.sumDur(mp.curItems))
                  + (mp.shuffle ? "  ·  " + mp.tx("aleatorio", "shuffled") : "")
            font.family: mp.fontB; font.pixelSize: mp.px(12); color: mp.cMuted
        }
    }
    Row {
        id: qhBtns
        anchors.right: parent.right
        anchors.rightMargin: mp.px(24)
        anchors.verticalCenter: parent.verticalCenter
        spacing: mp.px(8)
        PillBtn {
            mp: queueHeroRoot.mp
            glyph: "playlist_add"; label: mp.tx("Guardar como lista", "Save as playlist")
            enabled: mp.queue.length > 0
            onClicked: mp.newPlaylistDlg(mp.queue.slice())
        }
        PillBtn {
            mp: queueHeroRoot.mp
            glyph: "clear_all"; label: mp.tx("Vaciar", "Clear"); danger: true
            enabled: mp.queue.length > 0
            onClicked: mp.clearQueue()
        }
    }
}
