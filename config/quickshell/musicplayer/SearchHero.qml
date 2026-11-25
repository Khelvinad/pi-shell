import QtQuick

Column {
    id: searchHeroRoot
    required property var mp
    width: parent ? parent.width : 0
    Shelf {
        mp: searchHeroRoot.mp
        title: mp.tx("Álbumes", "Albums")
        showMore: mp.albumsView.length > 8
        onMore: mp.searchTab = "albums"
        model: mp.albumsView.slice(0, 20)
        delegate: AlbumCard {
            mp: searchHeroRoot.mp
            width: mp.cardW; height: mp.cardH
            title: modelData.name
            sub: modelData.artist + (modelData.year ? " · " + modelData.year : "")
            art: modelData.art
            onOpen: mp.go("album", modelData.key)
            onPlay: mp.playPaths(modelData.tracks.map(function (t) { return t.p; }), 0, modelData.name)
            onMenu: (x, y) => mp.albumMenu(modelData, x, y)
        }
    }
    Shelf {
        mp: searchHeroRoot.mp
        title: mp.tx("Artistas", "Artists")
        showMore: mp.artistsView.length > 8
        onMore: mp.searchTab = "artists"
        model: mp.artistsView.slice(0, 20)
        delegate: AlbumCard {
            mp: searchHeroRoot.mp
            width: mp.cardW; height: mp.cardH
            round: true
            glyph: "artist"
            title: modelData.name
            sub: mp.songsLabel(modelData.tracks.length)
            art: modelData.art
            onOpen: mp.go("artist", modelData.key)
            onPlay: mp.playPaths(mp.sortTracks(modelData.tracks, "album", true).map(function (t) { return t.p; }), 0, modelData.name)
            onMenu: (x, y) => mp.artistMenu(modelData, x, y)
        }
    }
    Shelf {
        mp: searchHeroRoot.mp
        title: mp.tx("Listas", "Playlists")
        showMore: mp.playlistsView.length > 8
        onMore: mp.searchTab = "playlists"
        model: mp.playlistsView.slice(0, 20)
        delegate: AlbumCard {
            mp: searchHeroRoot.mp
            width: mp.cardW; height: mp.cardH
            glyph: modelData.fav ? "favorite" : "queue_music"
            title: modelData.name
            sub: { var _p = mp.plRev; return mp.songsLabel(modelData.tracks.length); }
            arts: { var _r = mp.libRev, _p = mp.plRev; return mp.plArts(modelData); }
            canPlay: modelData.tracks.length > 0
            onOpen: mp.go("playlist", modelData.id)
            onPlay: mp.playPaths(modelData.tracks, 0, modelData.name)
            onMenu: (x, y) => mp.playlistMenu(modelData, x, y)
        }
    }
    Item {
        width: parent.width
        height: mp.curItems.length ? mp.px(56) : 0
        visible: height > 0
        Text {
            x: mp.px(24); anchors.verticalCenter: parent.verticalCenter
            text: mp.tx("Canciones", "Songs")
            font.family: mp.fontA; font.pixelSize: mp.px(22); font.weight: Font.DemiBold
            color: mp.cOnSurface
        }
    }
}
