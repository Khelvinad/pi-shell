import QtQuick
import QtQuick.Controls
import "../settingsapp" as SettingsApp
import "../appkit"
import "../ui" as RcUi

Item {
    id: mainArea
    property alias emptyLib: emptyLib
    property alias pageHead: pageHead
    required property var mp
    opacity: (1 - mp.ppProg) * mp.uiVis
    visible: mp.ppProg < 0.995 && mp.uiVis > 0.01
    transform: Translate { y: -mp.ppProg * mp.px(90) }
    x: mp.sideW
    y: mp.topH
    width: parent.width - mp.sideW - mp.px(12)
    height: parent.height - mp.topH - mp.barH

    Rectangle { anchors.fill: parent; radius: mp.rc(mp.px(32)); color: mp.bgPane }

    PageHead { id: pageHead; mp: mainArea.mp; mainArea: mainArea }

    SelectionBar { id: selBar; mp: mainArea.mp; mainArea: mainArea }

    Item {
        id: content
        anchors.top: selBar.bottom
        anchors.topMargin: selBar.visible ? mp.px(6) : 0
        anchors.bottom: parent.bottom
        width: parent.width

        SongListView { id: songList; mp: mainArea.mp; mainArea: mainArea }
        WheelCatcher { flick: songList; visible: songList.visible }

        GridView {
            RcUi.RoundClip { target: albumGrid }
            id: albumGrid
            anchors.fill: parent
            anchors.leftMargin: mp.px(16)
            anchors.rightMargin: mp.px(8)
            visible: mp.gridAlbums && !emptyLib.visible && !mp.searchBlank
            clip: true
            interactive: false
            model: mp.albumsView
            readonly property int cols: Math.max(2, Math.floor(width / mp.px(196)))
            cellWidth: Math.floor(width / cols)
            cellHeight: cellWidth + mp.px(76)
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: AppScrollBar {}
            footer: Item { width: 1; height: mp.px(24) }
            delegate: AlbumCard {
                mp: mainArea.mp
                width: albumGrid.cellWidth
                height: albumGrid.cellHeight
                title: modelData.name
                sub: modelData.artist + (modelData.year ? " · " + modelData.year : "")
                art: modelData.art
                onOpen: mp.go("album", modelData.key)
                onPlay: mp.playPaths(modelData.tracks.map(function (t) { return t.p; }), 0, modelData.name)
                onMenu: (x, y) => mp.albumMenu(modelData, x, y)
            }
            Text {
                anchors.centerIn: parent
                visible: mp.albumsView.length === 0
                width: Math.min(mp.px(420), parent.width - mp.px(40))
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: mp.search ? mp.tx("Sin resultados", "No results")
                    : mp.tx("No hay álbumes. Las canciones sin etiqueta de álbum no aparecen aquí: selecciónalas y usa «Crear álbum».", "No albums. Songs without an album tag don't show here: select them and use “Create album”.")
                font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cMuted
            }
        }
        WheelCatcher { flick: albumGrid; visible: albumGrid.visible }

        GridView {
            RcUi.RoundClip { target: artistGrid }
            id: artistGrid
            anchors.fill: parent
            anchors.leftMargin: mp.px(16)
            anchors.rightMargin: mp.px(8)
            visible: mp.gridArtists && !emptyLib.visible && !mp.searchBlank
            clip: true
            interactive: false
            model: mp.artistsView
            readonly property int cols: Math.max(2, Math.floor(width / mp.px(180)))
            cellWidth: Math.floor(width / cols)
            cellHeight: cellWidth + mp.px(76)
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: AppScrollBar {}
            footer: Item { width: 1; height: mp.px(24) }
            delegate: AlbumCard {
                mp: mainArea.mp
                width: artistGrid.cellWidth
                height: artistGrid.cellHeight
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
        WheelCatcher { flick: artistGrid; visible: artistGrid.visible }

        GridView {
            RcUi.RoundClip { target: plGrid }
            id: plGrid
            anchors.fill: parent
            anchors.leftMargin: mp.px(16)
            anchors.rightMargin: mp.px(8)
            visible: mp.gridLists && !mp.searchBlank
            clip: true
            interactive: false
            model: { var _p = mp.plRev; return mp.view === "search" ? mp.playlistsView : [{ _new: true }].concat(mp.playlists); }
            readonly property int cols: Math.max(2, Math.floor(width / mp.px(196)))
            cellWidth: Math.floor(width / cols)
            cellHeight: cellWidth + mp.px(76)
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: AppScrollBar {}
            footer: Item { width: 1; height: mp.px(24) }
            delegate: AlbumCard {
                mp: mainArea.mp
                width: plGrid.cellWidth
                height: plGrid.cellHeight
                isNew: !!modelData._new
                title: modelData._new ? mp.tx("Nueva lista", "New playlist") : modelData.name
                sub: { var _p = mp.plRev; return modelData._new ? mp.tx("Crea una colección propia", "Make your own collection") : mp.songsLabel(modelData.tracks.length); }
                arts: { var _r = mp.libRev, _p = mp.plRev; return modelData._new ? [] : mp.plArts(modelData); }
                glyph: modelData.fav ? "favorite" : "queue_music"
                canPlay: !modelData._new && modelData.tracks.length > 0
                onOpen: { if (modelData._new) mp.newPlaylistDlg([]); else mp.go("playlist", modelData.id); }
                onPlay: mp.playPaths(modelData.tracks, 0, modelData.name)
                onMenu: (x, y) => { if (!modelData._new) mp.playlistMenu(modelData, x, y); }
            }
        }
        WheelCatcher { flick: plGrid; visible: plGrid.visible }

        Item {
            anchors.fill: parent
            visible: mp.searchBlank
            Column {
                anchors.centerIn: parent
                spacing: mp.px(10)
                Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: "search"; size: mp.px(44); color: mp.cMutedDeep }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: mp.tx("Busca canciones, álbumes, artistas y listas", "Search songs, albums, artists and playlists")
                    font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cMuted
                }
            }
        }

        HomeView { id: homeFlick; mp: mainArea.mp; mainArea: mainArea }
        WheelCatcher { flick: homeFlick; visible: homeFlick.visible }

        ExploreView { id: exploreFlick; mp: mainArea.mp; mainArea: mainArea }
        WheelCatcher { flick: exploreFlick; visible: exploreFlick.visible }

        OnlineView { id: onlineView; mp: mainArea.mp; mainArea: mainArea }

        Item {
            id: settingsView
            anchors.fill: parent
            visible: mp.view === "settings" && !!mp.gs
            Column {
                id: setHead
                x: mp.px(24)
                width: parent.width - mp.px(48)
                spacing: mp.px(10)
                Item { width: 1; height: mp.px(6) }
                Text {
                    text: mp.tx("Ajustes", "Settings")
                    font.family: mp.fontA; font.pixelSize: mp.px(36); font.weight: Font.DemiBold
                    color: mp.cOnSurface
                }
                Text {
                    width: parent.width
                    text: mp.tx("Visualizador y traducción de letras", "Lyrics visualizer and translation")
                    font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cMuted
                    wrapMode: Text.WordWrap
                }
            }
            Item {
                anchors.top: setHead.bottom; anchors.topMargin: mp.px(14)
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                clip: true
                Loader {
                    anchors.fill: parent
                    active: settingsView.visible
                    sourceComponent: SettingsApp.SettingsMusicPage { visible: true }
                }
            }
        }

        EmptyLibrary { id: emptyLib; mp: mainArea.mp; mainArea: mainArea }
    }
}
