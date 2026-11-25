import QtQuick

Item {
    id: pageHead
    required property var mp
    required property var mainArea
    width: parent.width
    height: mp.isLibView ? mp.px(132) : (mp.view === "search" ? mp.px(64) : 0)
    visible: height > 1
    clip: true
    Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Column {
        visible: mp.isLibView
        x: mp.px(28); y: mp.px(18)
        spacing: mp.px(2)
        T { mp: mainArea.mp; role: "labelLarge"; emph: true; text: (mp.songsLabel(mp.tracks.length) + "  ·  " + mp.fmtLong(mp.sumDur(mp.tracks))).toUpperCase(); color: mp.cPrimary; font.letterSpacing: 1.1 }
        T { mp: mainArea.mp; role: "displaySmall"; emph: true; text: mp.tx("Biblioteca", "Library") }
    }
    Row {
        id: chipRow
        x: mp.px(28)
        y: mp.isLibView ? mp.px(90) : mp.px(18)
        spacing: mp.px(8)
        Repeater {
            model: mp.isLibView
                ? [{ v: "playlists", l: mp.tx("Listas", "Playlists") }, { v: "songs", l: mp.tx("Canciones", "Songs") },
                   { v: "albums", l: mp.tx("Álbumes", "Albums") }, { v: "artists", l: mp.tx("Artistas", "Artists") }]
                : [{ v: "all", l: mp.tx("Todo", "All") }, { v: "songs", l: mp.tx("Canciones", "Songs") },
                   { v: "albums", l: mp.tx("Álbumes", "Albums") }, { v: "artists", l: mp.tx("Artistas", "Artists") },
                   { v: "playlists", l: mp.tx("Listas", "Playlists") }]
            delegate: Chip {
                mp: mainArea.mp
                required property var modelData
                label: modelData.l
                active: mp.isLibView ? mp.view === modelData.v : mp.searchTab === modelData.v
                onClicked: { if (mp.isLibView) mp.go(modelData.v); else mp.searchTab = modelData.v; }
            }
        }
    }
    Row {
        anchors.right: parent.right; anchors.rightMargin: mp.px(20)
        y: chipRow.y
        height: mp.px(34)
        PillBtn {
            mp: mainArea.mp
            visible: mp.view === "search" && mp.search.trim() !== ""
            anchors.verticalCenter: parent.verticalCenter
            glyph: "cloud_download"
            label: mp.tx("Buscar en línea", "Search online")
            onClicked: { var q = mp.search; mp.go("online"); onlField.text = q; mp.onlineCheck(); mp.onlineSearch(q); }
        }
        IconBtn {
            mp: mainArea.mp
            visible: mp.view === "songs"
            anchors.verticalCenter: parent.verticalCenter
            glyph: "sort"
            tip: mp.tx("Ordenar", "Sort")
            onClicked: {
                var g = mapToItem(mp.rootBg, 0, height + 4);
                var opt = function (k, l, ic) {
                    return { icon: mp.sortKey === k ? (mp.sortAsc ? "arrow_upward" : "arrow_downward") : ic, label: l,
                             fn: function () { if (mp.sortKey === k) mp.sortAsc = !mp.sortAsc; else { mp.sortKey = k; mp.sortAsc = true; } } };
                };
                mp.openMenu([
                    opt("title", mp.tx("Título", "Title"), "title"),
                    opt("artist", mp.tx("Artista", "Artist"), "artist"),
                    opt("album", mp.tx("Álbum", "Album"), "album"),
                    opt("year", mp.tx("Año", "Year"), "calendar_month"),
                    opt("dur", mp.tx("Duración", "Duration"), "timer"),
                    opt("added", mp.tx("Añadidas recientemente", "Recently added"), "schedule")
                ], g.x - mp.px(180), g.y);
            }
        }
    }
}
