import QtQuick

HeroBox {
    id: albumHeroRoot
    required property var mp
    mp: albumHeroRoot.mp
    kicker: mp.tx("ÁLBUM", "ALBUM")
    title: mp.curAlbum ? mp.curAlbum.name : ""
    linkText: mp.curAlbum ? mp.curAlbum.artist : ""
    onLinkClicked: if (mp.curAlbum) mp.go("artist", mp.curAlbum.artist.toLowerCase())
    meta: mp.curAlbum ? [mp.curAlbum.year, mp.songsLabel(mp.curAlbum.tracks.length), mp.fmtLong(mp.curAlbum.dur), mp.curAlbum.genre].filter(Boolean).join("  ·  ") : ""
    arts: mp.curAlbum && mp.curAlbum.art ? [mp.curAlbum.art] : []
    glyph: "album"
    onPlayClicked: mp.playView(false)
    onShuffleClicked: mp.playView(true)
    editTip: mp.tx("Editar álbum (nombre, artista, año, carátula…)", "Edit album (name, artist, year, cover…)")
    onEditClicked: if (mp.curAlbum) mp.openEditor(mp.curAlbum.tracks.map(function (t) { return t.p; }), "album")
    onMoreClicked: (x, y) => { if (mp.curAlbum) mp.albumMenu(mp.curAlbum, x, y); }
}
