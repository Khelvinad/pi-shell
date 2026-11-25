import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Item {
    id: onlineView
    required property var mp
    required property var mainArea
    anchors.fill: parent
    visible: mp.view === "online"
    Column {
        id: onlHead
        x: mp.px(24)
        width: parent.width - mp.px(48)
        spacing: mp.px(10)
        Item { width: 1; height: mp.px(6) }
        Text {
            text: mp.tx("En línea", "Online")
            font.family: mp.fontA; font.pixelSize: mp.px(36); font.weight: Font.DemiBold
            color: mp.cOnSurface
        }
        Text {
            width: parent.width
            text: mp.tx("Busca una canción y descárgala a tu biblioteca con spotdl, con la letra sincronizada.", "Search for a song and download it to your library with spotdl, with synced lyrics.")
            font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cMuted
            wrapMode: Text.WordWrap
        }
        Row {
            spacing: mp.px(10)
            Field {
                id: onlField
                mp: mainArea.mp
                width: Math.min(mp.px(560), onlHead.width - mp.px(120))
                height: mp.px(56)
                glyph: "cloud_download"
                placeholder: mp.tx("Canción, artista o «Artista - Título»", "Song, artist or “Artist - Title”")
                onAccepted: mp.onlineSearch(text)
                onEscaped: mp.refocus()
            }
            PillBtn { mp: mainArea.mp; glyph: "search"; label: mp.tx("Buscar", "Search"); primary: true; implicitHeight: mp.px(56); enabled: !mp.onlineBusy; onClicked: mp.onlineSearch(onlField.text) }
        }
        Row {
            spacing: mp.px(10)
            height: mp.px(36)
            Text { anchors.verticalCenter: parent.verticalCenter; text: mp.tx("Letra sincronizada", "Synced lyrics"); font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cOnSurfVar }
            Toggle { mp: mainArea.mp; anchors.verticalCenter: parent.verticalCenter; checked: mp.dlSynced; onToggled: { mp.dlSynced = !mp.dlSynced; mp.savePrefs(); } }
            Item { width: mp.px(14); height: 1 }
            Text { anchors.verticalCenter: parent.verticalCenter; text: mp.tx("Formato", "Format"); font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cOnSurfVar }
            Repeater {
                model: ["mp3", "flac", "m4a", "opus"]
                Chip { mp: mainArea.mp; anchors.verticalCenter: parent.verticalCenter; label: modelData; active: mp.dlFormat === modelData; onClicked: { mp.dlFormat = modelData; mp.savePrefs(); } }
            }
        }
    }
    Column {
        visible: !mp.onlineAvail || mp.onlineErr !== "" || mp.onlineBusy || (mp.onlineSearched && mp.onlineRes.length === 0)
        anchors.top: onlHead.bottom; anchors.topMargin: mp.px(40)
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(mp.px(460), parent.width - mp.px(48))
        spacing: mp.px(10)
        MorphLoader { mp: mainArea.mp; anchors.horizontalCenter: parent.horizontalCenter; size: mp.px(64); visible: mp.onlineBusy; running: visible }
        ShapeView {
            id: onlSpin
            mp: mainArea.mp
            visible: !mp.onlineBusy
            anchors.horizontalCenter: parent.horizontalCenter
            width: mp.px(72); height: width
            from: "Cookie9Sided"; to: "Cookie9Sided"
            fill: mp.onlineAvail ? mp.m3SecCont : mp.m3ErrCont
            Glyph { anchors.centerIn: parent; text: mp.onlineAvail ? "search_off" : "error"; size: mp.px(32); color: mp.onlineAvail ? mp.m3OnSecCont : mp.m3OnErrCont }
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cOnSurfVar
            text: mp.onlineBusy ? mp.tx("Buscando…", "Searching…")
                : !mp.onlineAvail ? mp.tx("No se encontró spotdl. Instálalo con «pip install spotdl» (o pipx) y asegúrate de que esté en el PATH; también necesitas ffmpeg.", "spotdl wasn't found. Install it with “pip install spotdl” (or pipx) and make sure it's in PATH; you also need ffmpeg.")
                : mp.onlineErr !== "" ? mp.tx("No se pudo buscar: ", "Search failed: ") + mp.onlineErr
                : mp.tx("Sin resultados para «", "No results for “") + mp.onlineQ + mp.tx("»", "”")
        }
    }
    ListView {
        RcUi.RoundClip { target: onlList }
        id: onlList
        anchors.top: onlHead.bottom; anchors.topMargin: mp.px(14)
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.leftMargin: mp.px(14); anchors.rightMargin: mp.px(14)
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        model: mp.onlineRes
        ScrollBar.vertical: AppScrollBar {}
        spacing: 0
        delegate: OnlineRow { mp: mainArea.mp; width: onlList.width; it: modelData; first: index === 0; last: index === onlList.count - 1 }
    }
    WheelCatcher { flick: onlList; visible: onlineView.visible }
}
