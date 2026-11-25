import QtQuick

HeroBox {
    id: collectionHeroRoot
    required property var mp
    mp: collectionHeroRoot.mp
    kicker: mp.tx("COLECCIÓN", "COLLECTION")
    title: mp.collection.name
    meta: mp.songsLabel(mp.curItems.length) + "  ·  " + mp.fmtLong(mp.sumDur(mp.curItems))
    arts: mp.artsOf(mp.curItems)
    glyph: "library_music"
    showEdit: false
    canPlay: mp.curItems.length > 0
    onPlayClicked: mp.playView(false)
    onShuffleClicked: mp.playView(true)
    onMoreClicked: (x, y) => mp.listMenu(mp.collection.name, mp.curItems.map(function (t) { return t.p; }), x, y)
}
