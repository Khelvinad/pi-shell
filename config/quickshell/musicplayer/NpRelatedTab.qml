import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Flickable {
    RcUi.RoundClip { target: relFlick }
    id: relFlick
    required property var mp
    required property var playerPage
    anchors.fill: parent
    visible: mp.panelTab === "related"
    clip: true
    interactive: false
    contentHeight: relCol.height + mp.px(12)
    boundsBehavior: Flickable.StopAtBounds
    Column {
        id: relCol
        width: relFlick.width
        Item {
            width: parent.width; height: mp.px(44)
            visible: !!mp.curAlbumObj && mp.curAlbumObj.tracks.length > 1
            Text {
                x: mp.px(8); anchors.verticalCenter: parent.verticalCenter
                width: parent.width - mp.px(16)
                elide: Text.ElideRight; RcUi.Marquee {}
                text: mp.curAlbumObj ? mp.tx("Del álbum «", "From the album “") + mp.curAlbumObj.name + mp.tx("»", "”") : ""
                font.family: mp.fontA; font.pixelSize: mp.px(22); font.weight: Font.DemiBold
                color: mp.cOnSurface
            }
        }
        Repeater {
            model: mp.curAlbumObj && mp.curAlbumObj.tracks.length > 1 ? mp.curAlbumObj.tracks : []
            delegate: MiniSong {
                mp: playerPage.mp
                required property var modelData
                required property int index
                width: relCol.width
                tr: modelData
                onPlay: mp.playPaths(mp.curAlbumObj.tracks.map(function (t) { return t.p; }), index, mp.curAlbumObj.name)
                onMenu: (x, y) => mp.trackMenu(modelData, x, y)
            }
        }
        Item {
            width: parent.width; height: mp.px(52)
            visible: mp.curArtistRest.length > 0
            Text {
                x: mp.px(8); anchors.verticalCenter: parent.verticalCenter
                width: parent.width - mp.px(16)
                elide: Text.ElideRight; RcUi.Marquee {}
                text: mp.curArtistObj ? mp.tx("Más de ", "More from ") + mp.curArtistObj.name : ""
                font.family: mp.fontA; font.pixelSize: mp.px(22); font.weight: Font.DemiBold
                color: mp.cOnSurface
            }
        }
        Repeater {
            model: mp.curArtistRest
            delegate: MiniSong {
                mp: playerPage.mp
                required property var modelData
                required property int index
                width: relCol.width
                tr: modelData
                onPlay: mp.playPaths(mp.curArtistRest.map(function (t) { return t.p; }), index, mp.curArtistObj.name)
                onMenu: (x, y) => mp.trackMenu(modelData, x, y)
            }
        }
        Shelf {
            mp: playerPage.mp
            title: mp.tx("Álbumes del artista", "Albums by this artist")
            pad: mp.px(12)
            itemH: mp.cardH
            model: mp.curArtistOtherAlbums
            delegate: AlbumCard {
                mp: playerPage.mp
                width: mp.cardW; height: mp.cardH
                title: modelData.name
                sub: modelData.year || mp.songsLabel(modelData.tracks.length)
                art: modelData.art
                onOpen: mp.go("album", modelData.key)
                onPlay: mp.playPaths(modelData.tracks.map(function (t) { return t.p; }), 0, modelData.name)
                onMenu: (x, y) => mp.albumMenu(modelData, x, y)
            }
        }
        Text {
            visible: !mp.curAlbumObj && mp.curArtistRest.length === 0
            width: parent.width
            topPadding: mp.px(40)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: mp.cur ? mp.tx("No hay más música relacionada en tu biblioteca", "No related music in your library") : mp.tx("Reproduce algo para ver canciones relacionadas", "Play something to see related songs")
            font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cMuted
        }
    }
    ScrollBar.vertical: AppScrollBar {}
}
