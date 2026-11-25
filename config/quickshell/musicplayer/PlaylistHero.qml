import QtQuick

HeroBox {
    id: playlistHeroRoot
    required property var mp
    mp: playlistHeroRoot.mp
    kicker: mp.tx("LISTA", "PLAYLIST")
    title: mp.curPlaylist ? mp.curPlaylist.name : ""
    desc: mp.curPlaylist ? (mp.curPlaylist.desc || "") : ""
    meta: { var _p = mp.plRev; return mp.curPlaylist ? mp.songsLabel(mp.curPlaylist.tracks.length) + "  ·  " + mp.fmtLong(mp.plDuration(mp.curPlaylist)) : ""; }
    arts: { var _r = mp.libRev, _p = mp.plRev; return mp.plArts(mp.curPlaylist); }
    glyph: "queue_music"
    canPlay: mp.curItems.length > 0
    editTip: mp.tx("Renombrar", "Rename")
    onPlayClicked: mp.playView(false)
    onShuffleClicked: mp.playView(true)
    onEditClicked: if (mp.curPlaylist) mp.renamePlaylistDlg(mp.curPlaylist.id)
    onArtClicked: if (mp.curPlaylist) mp.coverPlaylist(mp.curPlaylist.id)
    artTip: mp.tx("Cambiar portada", "Change cover")
    onMoreClicked: (x, y) => { if (mp.curPlaylist) mp.playlistMenu(mp.curPlaylist, x, y); }
}
