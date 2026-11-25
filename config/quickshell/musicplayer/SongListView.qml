import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

ListView {
    RcUi.RoundClip { target: songList }
    id: songList
    required property var mp
    required property var mainArea
    anchors.fill: parent
    visible: mp.listMode && !mainArea.emptyLib.visible && !mp.searchBlank
    clip: true
    model: mp.curItems
    reuseItems: true
    cacheBuffer: mp.px(600)
    boundsBehavior: Flickable.StopAtBounds
    interactive: false
    readonly property bool wide: width > mp.px(700)
    function toTop() { positionViewAtBeginning(); toTopTimer.restart(); }
    Timer { id: toTopTimer; interval: 30; onTriggered: { songList.contentY = songList.originY; songList.positionViewAtBeginning(); } }
    readonly property bool showAlbumCol: wide && mp.view !== "album"
    readonly property bool showCover: mp.view !== "album"
    header: Column {
        width: songList.width
        Loader {
            width: parent.width
            sourceComponent: mp.view === "album" ? mp.albumHero : mp.view === "artist" ? mp.artistHero
                           : mp.view === "playlist" ? mp.playlistHero : mp.view === "queue" ? mp.queueHero
                           : mp.view === "collection" ? mp.collectionHero
                           : mp.view === "search" ? (mp.searchTab === "all" ? mp.searchHero : mp.searchSongsHero) : mp.songsHero
        }
        Item {
            width: parent.width
            height: mp.px(34)
            visible: mp.curItems.length > 0
            Row {
                x: mp.px(28); width: parent.width - mp.px(48)
                height: parent.height
                Item {
                    width: mp.px(40); height: parent.height
                    Text { anchors.centerIn: parent; text: "#"; font.family: mp.fontB; font.pixelSize: mp.px(12); color: mp.cMuted }
                }
                Item { width: songList.showCover ? mp.px(60) : mp.px(4); height: 1 }
                ColHead {
                    mp: mainArea.mp
                    width: parent.width - mp.px(40) - (songList.showCover ? mp.px(60) : mp.px(4)) - (songList.showAlbumCol ? parent.width * 0.28 : 0) - mp.px(152)
                    label: mp.tx("Título", "Title"); key: "title"
                }
                ColHead { mp: mainArea.mp; visible: songList.showAlbumCol; width: parent.width * 0.28; label: mp.tx("Álbum", "Album"); key: "album" }
                Item { width: mp.px(44); height: 1 }
                ColHead { mp: mainArea.mp; width: mp.px(64); label: mp.tx("Duración", "Time"); key: "dur"; alignRight: true }
            }
            Item { width: 1; height: 1 }
        }
        Item { width: 1; height: mp.px(4) }
    }
    footer: Item {
        width: songList.width
        height: mp.curItems.length || mp.searchHasOther ? mp.px(28) : mp.px(220)
        Column {
            anchors.centerIn: parent
            visible: mp.curItems.length === 0 && !mp.searchHasOther
            spacing: mp.px(8)
            Glyph {
                anchors.horizontalCenter: parent.horizontalCenter
                text: mp.search ? "search_off" : mp.view === "queue" ? "queue_music" : "music_off"
                size: mp.px(42); color: mp.cMutedDeep
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: mp.search ? mp.tx("Sin resultados para «", "No results for “") + mp.search + mp.tx("»", "”")
                    : mp.view === "queue" ? mp.tx("La cola está vacía", "The queue is empty")
                    : mp.view === "playlist" ? mp.tx("Esta lista está vacía", "This playlist is empty")
                    : mp.tx("No hay canciones", "No songs")
                font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cMuted
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: mp.view === "playlist" && !mp.search
                width: Math.min(mp.px(380), songList.width - mp.px(40))
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: mp.tx("Añade canciones con clic derecho → «Añadir a una lista…»", "Add songs with right click → “Add to playlist…”")
                font.family: mp.fontB; font.pixelSize: mp.px(12); color: mp.cMuted
            }
        }
    }
    delegate: SongRow {
        mp: mainArea.mp
        width: songList.width
        showCover: songList.showCover
        showAlbum: songList.showAlbumCol
    }
    ScrollBar.vertical: AppScrollBar {}
    Connections {
        target: mp
        function onViewChanged() { songList.toTop(); }
        function onViewArgChanged() { songList.toTop(); }
    }
}
