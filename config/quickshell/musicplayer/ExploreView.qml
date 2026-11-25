import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Flickable {
    RcUi.RoundClip { target: exploreFlick }
    id: exploreFlick
    required property var mp
    required property var mainArea
    anchors.fill: parent
    visible: mp.view === "explore" && !mainArea.emptyLib.visible
    clip: true
    interactive: false
    contentWidth: width
    contentHeight: exploreCol.height + mp.px(28)
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: AppScrollBar {}
    Column {
        id: exploreCol
        width: exploreFlick.width
        spacing: mp.px(12)
        Item {
            width: parent.width; height: mp.px(76)
            Text {
                x: mp.px(24); anchors.verticalCenter: parent.verticalCenter
                text: mp.tx("Explorar", "Explore")
                font.family: mp.fontA; font.pixelSize: mp.px(36); font.weight: Font.DemiBold
                color: mp.cOnSurface
            }
        }
        Row {
            x: mp.px(24)
            width: parent.width - mp.px(48)
            spacing: mp.px(10)
            Tile {
                mp: mainArea.mp
                width: (parent.width - parent.spacing * 2) / 3
                glyph: "new_releases"; tint: mp.cPrimary; shape: "Sunny"
                label: mp.tx("Novedades", "New additions"); sub: mp.tx("Lo último que añadiste", "Latest additions")
                onClicked: mp.go("collection", "recent")
            }
            Tile {
                mp: mainArea.mp
                width: (parent.width - parent.spacing * 2) / 3
                glyph: "shuffle"; tint: mp.cTertiary; shape: "SoftBurst"
                label: mp.tx("Aleatorio total", "Shuffle everything"); sub: mp.songsLabel(mp.tracks.length)
                onClicked: mp.shufflePaths(mp.tracks.map(function (t) { return t.p; }), "")
            }
            Tile {
                mp: mainArea.mp
                width: (parent.width - parent.spacing * 2) / 3
                glyph: "favorite"; tint: mp.cAccent; shape: "Heart"
                label: mp.tx("Me gusta", "Liked songs"); sub: { var _p = mp.plRev; var pl = mp.playlistById("liked"); return mp.songsLabel(pl ? pl.tracks.length : 0); }
                onClicked: mp.go("playlist", "liked")
            }
        }
        Item {
            width: parent.width; height: mp.px(48)
            visible: mp.genreData.list.length > 0
            Text { x: mp.px(24); anchors.verticalCenter: parent.verticalCenter; text: mp.tx("Géneros", "Genres"); font.family: mp.fontA; font.pixelSize: mp.px(22); font.weight: Font.DemiBold; color: mp.cOnSurface }
        }
        Flow {
            x: mp.px(24)
            width: parent.width - mp.px(48)
            spacing: mp.px(10)
            readonly property int cols: width > mp.px(900) ? 4 : 3
            Repeater {
                model: mp.genreData.list.slice(0, 24)
                delegate: Tile {
                    mp: mainArea.mp
                    required property var modelData
                    required property int index
                    width: Math.floor((parent.width - (parent.cols - 1) * parent.spacing) / parent.cols)
                    glyph: "graphic_eq"
                    shape: ["Cookie9Sided", "Flower", "Clover4Leaf", "Pentagon", "Gem", "Cookie6Sided"][index % 6]
                    tint: [mp.cPrimary, mp.cTertiary, mp.cAccent, mp.cPositive][index % 4]
                    label: modelData.name
                    sub: mp.songsLabel(modelData.tracks.length)
                    onClicked: mp.go("collection", "genre:" + modelData.key)
                }
            }
        }
        Item {
            width: parent.width; height: mp.px(48)
            visible: mp.decadeData.list.length > 0
            Text { x: mp.px(24); anchors.verticalCenter: parent.verticalCenter; text: mp.tx("Décadas", "Decades"); font.family: mp.fontA; font.pixelSize: mp.px(22); font.weight: Font.DemiBold; color: mp.cOnSurface }
        }
        Flow {
            x: mp.px(24)
            width: parent.width - mp.px(48)
            spacing: mp.px(10)
            readonly property int cols: width > mp.px(900) ? 4 : 3
            Repeater {
                model: mp.decadeData.list
                delegate: Tile {
                    mp: mainArea.mp
                    required property var modelData
                    required property int index
                    width: Math.floor((parent.width - (parent.cols - 1) * parent.spacing) / parent.cols)
                    glyph: "calendar_month"
                    shape: ["Arch", "Pill", "Square", "Cookie4Sided"][index % 4]
                    tint: [mp.cTertiary, mp.cPrimary, mp.cPositive, mp.cAccent][index % 4]
                    label: modelData.name
                    sub: mp.songsLabel(modelData.tracks.length)
                    onClicked: mp.go("collection", "decade:" + modelData.key)
                }
            }
        }
        Shelf {
            mp: mainArea.mp
            title: mp.tx("Álbumes nuevos", "New albums")
            model: mp.newAlbums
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
            title: mp.tx("Mixes", "Mixes")
            model: mp.mixes
            delegate: AlbumCard {
                mp: mainArea.mp
                width: mp.cardW; height: mp.cardH
                glyph: "auto_awesome"
                title: modelData.name
                sub: modelData.sub
                arts: modelData.arts
                onOpen: mp.go("collection", "mix:" + index)
                onPlay: mp.playPaths(modelData.tracks.map(function (t) { return t.p; }), 0, modelData.name)
                onMenu: (x, y) => mp.listMenu(modelData.name, modelData.tracks.map(function (t) { return t.p; }), x, y)
            }
        }
    }
}
