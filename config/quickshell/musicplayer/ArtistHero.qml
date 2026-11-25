import QtQuick
import "../ui" as RcUi

Column {
    id: artistHeroRoot
    required property var mp
    width: parent ? parent.width : 0
    HeroBox {
        mp: artistHeroRoot.mp
        width: parent.width
        round: true
        kicker: mp.tx("ARTISTA", "ARTIST")
        title: mp.curArtist ? mp.curArtist.name : ""
        meta: mp.curArtist ? [mp.curArtistAlbums.length ? (mp.curArtistAlbums.length === 1 ? mp.tx("1 álbum", "1 album") : mp.curArtistAlbums.length + mp.tx(" álbumes", " albums")) : "",
                              mp.songsLabel(mp.curArtist.tracks.length), mp.fmtLong(mp.sumDur(mp.curArtist.tracks))].filter(Boolean).join("  ·  ") : ""
        arts: mp.curArtist && mp.curArtist.art ? [mp.curArtist.art] : []
        glyph: "artist"
        showEdit: false
        onPlayClicked: mp.playView(false)
        onShuffleClicked: mp.playView(true)
        onMoreClicked: (x, y) => { if (mp.curArtist) mp.artistMenu(mp.curArtist, x, y); }
    }
    Text {
        visible: mp.curArtistAlbums.length > 0
        x: mp.px(24)
        topPadding: mp.px(4)
        bottomPadding: mp.px(6)
        text: mp.tx("Álbumes", "Albums")
        font.family: mp.fontA; font.pixelSize: mp.px(22); font.weight: Font.DemiBold
        color: mp.cOnSurface
    }
    ListView {
        RcUi.RoundClip { target: artAlbums }
        id: artAlbums
        visible: mp.curArtistAlbums.length > 0
        x: mp.px(16)
        width: parent.width - mp.px(32)
        height: visible ? mp.px(200) : 0
        orientation: ListView.Horizontal
        clip: true
        spacing: 0
        boundsBehavior: Flickable.StopAtBounds
        model: mp.curArtistAlbums
        delegate: AlbumCard {
            mp: artistHeroRoot.mp
            width: mp.px(158); height: mp.px(200)
            title: modelData.name
            sub: modelData.year || mp.songsLabel(modelData.tracks.length)
            art: modelData.art
            onOpen: mp.go("album", modelData.key)
            onPlay: mp.playPaths(modelData.tracks.map(function (t) { return t.p; }), 0, modelData.name)
            onMenu: (x, y) => mp.albumMenu(modelData, x, y)
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: (w) => {
                var d = w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
                artAlbums.contentX = Math.max(0, Math.min(artAlbums.contentWidth - artAlbums.width, artAlbums.contentX - d));
            }
        }
    }
    Text {
        x: mp.px(24)
        topPadding: mp.px(10)
        bottomPadding: mp.px(2)
        text: mp.tx("Canciones", "Songs")
        font.family: mp.fontA; font.pixelSize: mp.px(22); font.weight: Font.DemiBold
        color: mp.cOnSurface
    }
}
