import QtQuick
import "../ui" as RcUi

Item {
    id: ppLeft
    required property var mp
    required property var playerPage
    x: 0; y: playerPage.ppTop.height
    width: playerPage.leftW
    height: parent.height - playerPage.ppTop.height
    Column {
        anchors.centerIn: parent
        width: parent.width - mp.px(64)
        spacing: mp.px(10)
        ArtGear {
            id: npArt
            mp: playerPage.mp
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(mp.px(160), Math.min(parent.width, mp.px(430), ppLeft.height - mp.px(210)))
            height: width
            artPath: mp.cur ? (mp.cur.art || "") : ""
            pct: mp.pct
            running: mp.playing && mp.playerOpen
            MouseArea {
                anchors.fill: parent
                anchors.margins: parent.width * 0.12
                cursorShape: mp.cur ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: if (mp.cur && !mp.cur.loose && mp.cur.al) mp.go("album", mp.albumKeyOf(mp.cur))
                onDoubleClicked: if (mp.curPath) mp.openEditor([mp.curPath], "tags")
            }
        }
        Item { width: 1; height: mp.px(4) }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: mp.cur ? mp.cur.t : mp.tx("Nada sonando", "Nothing playing")
            elide: Text.ElideRight; RcUi.Marquee {}
            font.family: mp.fontA; font.pixelSize: mp.px(28); font.weight: Font.DemiBold
            color: mp.cOnSurface
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: mp.cur ? mp.artistOf(mp.cur) + (mp.cur.al ? "  ·  " + mp.cur.al : "")
                         : mp.tx("Elige una canción para empezar", "Pick a song to start")
            elide: Text.ElideRight; RcUi.Marquee {}
            font.family: mp.fontB; font.pixelSize: mp.px(14)
            color: npArtistHov.hovered && mp.cur ? mp.cPrimary : mp.cOnSurfVar
            HoverHandler { id: npArtistHov; cursorShape: mp.cur ? Qt.PointingHandCursor : Qt.ArrowCursor }
            TapHandler { onTapped: if (mp.cur && !mp.cur.loose) mp.go("artist", mp.albumArtistOf(mp.cur).toLowerCase()) }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: mp.px(6)
            visible: !!mp.cur
            IconBtn {
                mp: playerPage.mp
                readonly property bool liked: mp.cur ? mp.isLiked(mp.curPath) : false
                variant: "tonal"; implicitWidth: mp.px(48); implicitHeight: mp.px(48)
                glyph: "favorite"
                glyphColor: liked ? mp.cTertiary : mp.cOnSurfVar
                tip: liked ? mp.tx("Quitar de «Me gusta»", "Remove from Liked") : mp.tx("Me gusta", "Like")
                onClicked: mp.likePaths([mp.curPath])
            }
            IconBtn { mp: playerPage.mp; variant: "tonal"; implicitWidth: mp.px(48); implicitHeight: mp.px(48); glyph: "playlist_add"; tip: mp.tx("Añadir a una lista…", "Add to playlist…"); onClicked: mp.addToDlg([mp.curPath]) }
            IconBtn { mp: playerPage.mp; variant: "tonal"; implicitWidth: mp.px(48); implicitHeight: mp.px(48); glyph: "edit"; tip: mp.tx("Editar etiquetas (Ctrl+E)", "Edit tags (Ctrl+E)"); onClicked: mp.openEditor([mp.curPath], "tags") }
            IconBtn { mp: playerPage.mp; variant: "tonal"; implicitWidth: mp.px(48); implicitHeight: mp.px(48); glyph: "lyrics"; active: mp.panelTab === "lyrics"; tip: mp.tx("Letra", "Lyrics"); onClicked: mp.panelTab = "lyrics" }
        }
    }
}
