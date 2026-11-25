import QtQuick

Item {
    id: songsHeroRoot
    required property var mp
    width: parent ? parent.width : 0
    height: mp.curItems.length ? mp.px(56) : 0
    visible: height > 0
    Row {
        x: mp.px(24)
        anchors.verticalCenter: parent.verticalCenter
        spacing: mp.px(8)
        PillBtn { mp: songsHeroRoot.mp; glyph: "play_arrow"; label: mp.tx("Reproducir", "Play"); primary: true; onClicked: mp.playView(false) }
        PillBtn { mp: songsHeroRoot.mp; glyph: "shuffle"; label: mp.tx("Aleatorio", "Shuffle"); onClicked: mp.playView(true) }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: mp.px(8)
            text: mp.songsLabel(mp.curItems.length) + " · " + mp.fmtLong(mp.sumDur(mp.curItems))
                  + (mp.search ? "" : "  ·  " + mp.tx("orden: ", "sort: ") + ({ title: mp.tx("título", "title"), artist: mp.tx("artista", "artist"), album: mp.tx("álbum", "album"), year: mp.tx("año", "year"), dur: mp.tx("duración", "duration"), added: mp.tx("recientes", "recent") })[mp.sortKey])
            font.family: mp.fontB; font.pixelSize: mp.px(12)
            color: mp.cMuted
        }
    }
}
