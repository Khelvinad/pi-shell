import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Flickable {
    RcUi.RoundClip { target: homeFlick }
    id: homeFlick
    required property var mp
    required property var mainArea
    anchors.fill: parent
    visible: mp.view === "home" && !mainArea.emptyLib.visible
    clip: true
    interactive: false
    contentWidth: width
    contentHeight: homeCol.height + mp.px(28)
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: AppScrollBar {}
    Column {
        id: homeCol
        width: homeFlick.width
        spacing: mp.px(12)
        Item { width: 1; height: mp.px(4) }
        Rectangle {
            x: mp.px(16)
            width: parent.width - mp.px(32)
            height: Math.max(mp.px(240), heroCol.implicitHeight + mp.px(72))
            radius: mp.rc(mp.px(48))
            color: mp.cPrimCont
            clip: true
            AutoShape {
                mp: mainArea.mp
                width: mp.px(320); height: width
                x: parent.width - mp.px(400); y: -mp.px(60)
                fill: mp.ga(mp.cPrimary, 0.28)
                interval: 2200
                spinStep: 60
                running: homeFlick.visible
            }
            AutoShape {
                mp: mainArea.mp
                width: mp.px(150); height: width
                x: parent.width - mp.px(520); y: mp.px(130)
                seq: ["Flower", "Cookie6Sided", "Clover4Leaf", "Sunny", "Pill", "Gem"]
                fill: mp.cTertiary
                interval: 1500
                morphToken: "spatialDefault"
                running: homeFlick.visible
            }
            Column {
                id: heroCol
                x: mp.px(36)
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(parent.width * 0.6, mp.px(640))
                spacing: mp.px(12)
                T {
                    mp: mainArea.mp
                    width: parent.width
                    role: "labelLarge"; emph: true
                    text: (mp.songsLabel(mp.tracks.length) + "  ·  " + mp.fmtLong(mp.sumDur(mp.tracks))).toUpperCase()
                    color: mp.m3OnPrimCont
                    font.letterSpacing: 1.4
                }
                T {
                    mp: mainArea.mp
                    width: parent.width
                    role: "displayMedium"; emph: true
                    text: mp.greeting()
                    color: mp.m3OnPrimCont
                }
                Item { width: 1; height: mp.px(4) }
                Row {
                    spacing: mp.px(12)
                    PillBtn { mp: mainArea.mp; glyph: "shuffle"; label: mp.tx("Aleatorio", "Shuffle"); primary: true; implicitHeight: mp.px(56); onClicked: mp.shufflePaths(mp.tracks.map(function (t) { return t.p; }), "") }
                    PillBtn { mp: mainArea.mp; glyph: "play_arrow"; label: mp.tx("Reproducir todo", "Play all"); implicitHeight: mp.px(56); onClicked: mp.playPaths(mp.sortTracks(mp.tracks, mp.sortKey, mp.sortAsc).map(function (t) { return t.p; }), 0, "") }
                }
            }
        }
        Shelf {
            mp: mainArea.mp
            title: mp.tx("Volver a escuchar", "Listen again")
            model: mp.recentTracks
            delegate: AlbumCard {
                mp: mainArea.mp
                width: mp.cardW; height: mp.cardH
                glyph: "music_note"
                title: modelData.t
                sub: mp.artistOf(modelData)
                art: modelData.art
                onOpen: mp.playPaths(mp.recentTracks.map(function (t) { return t.p; }), index, mp.tx("Volver a escuchar", "Listen again"))
                onPlay: mp.playPaths(mp.recentTracks.map(function (t) { return t.p; }), index, mp.tx("Volver a escuchar", "Listen again"))
                onMenu: (x, y) => mp.trackMenu(modelData, x, y)
            }
        }
        Column {
            width: parent.width
            visible: mp.quickPicks.length > 0
            Item {
                width: parent.width; height: mp.px(52)
                Text {
                    x: mp.px(24); anchors.verticalCenter: parent.verticalCenter
                    text: mp.tx("Selección rápida", "Quick picks")
                    font.family: mp.fontA; font.pixelSize: mp.px(22); font.weight: Font.DemiBold
                    color: mp.cOnSurface
                }
            }
            Grid {
                x: mp.px(16)
                width: parent.width - mp.px(32)
                columns: width > mp.px(900) ? 3 : 2
                columnSpacing: mp.px(8)
                rowSpacing: 0
                Repeater {
                    model: mp.quickPicks
                    delegate: MiniSong {
                        mp: mainArea.mp
                        required property var modelData
                        required property int index
                        width: (parent.width - (parent.columns - 1) * parent.columnSpacing) / parent.columns
                        tr: modelData
                        onPlay: mp.playPaths(mp.quickPicks.map(function (t) { return t.p; }), index, mp.tx("Selección rápida", "Quick picks"))
                        onMenu: (x, y) => mp.trackMenu(modelData, x, y)
                    }
                }
            }
        }
        Shelf {
            mp: mainArea.mp
            title: mp.tx("Álbumes", "Albums")
            showMore: mp.albumData.list.length > 8
            onMore: mp.go("albums")
            model: mp.albumData.list.slice(0, 20)
            delegate: AlbumCard {
                mp: mainArea.mp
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
            mp: mainArea.mp
            title: mp.tx("Artistas", "Artists")
            showMore: mp.artistData.list.length > 8
            onMore: mp.go("artists")
            model: mp.artistData.list.slice(0, 20)
            delegate: AlbumCard {
                mp: mainArea.mp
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
            mp: mainArea.mp
            title: mp.tx("Tus listas", "Your playlists")
            showMore: true
            onMore: mp.go("playlists")
            model: { var _p = mp.plRev; return mp.playlists.slice(0, 20); }
            delegate: AlbumCard {
                mp: mainArea.mp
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
        Shelf {
            mp: mainArea.mp
            title: mp.tx("Añadidas recientemente", "Recently added")
            showMore: true
            onMore: mp.go("collection", "recent")
            model: mp.addedTracks
            delegate: AlbumCard {
                mp: mainArea.mp
                width: mp.cardW; height: mp.cardH
                glyph: "music_note"
                title: modelData.t
                sub: mp.artistOf(modelData)
                art: modelData.art
                onOpen: mp.playPaths(mp.addedTracks.map(function (t) { return t.p; }), index, mp.tx("Añadidas recientemente", "Recently added"))
                onPlay: mp.playPaths(mp.addedTracks.map(function (t) { return t.p; }), index, mp.tx("Añadidas recientemente", "Recently added"))
                onMenu: (x, y) => mp.trackMenu(modelData, x, y)
            }
        }
    }
}
