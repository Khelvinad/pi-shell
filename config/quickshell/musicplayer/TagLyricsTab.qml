import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Item {
    id: edLyrTab
    required property var mp
    required property var edLayer
    anchors.top: edLayer.edHead.bottom; anchors.topMargin: mp.px(16)
    anchors.bottom: edLayer.edFoot.top; anchors.bottomMargin: mp.px(8)
    x: mp.px(22)
    width: parent.width - mp.px(44)
    visible: mp.edTab === "lyrics" && !mp.edMulti
    readonly property bool synced: /\[\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?\]/.test(mp.edLyrics)
    readonly property bool isPlayingThis: mp.edPaths.length === 1 && mp.edPaths[0] === mp.curPath

    Flow {
        id: edLyrTools
        width: parent.width
        spacing: mp.px(6)
        PillBtn {
            mp: edLayer.mp
            glyph: mp.edFetching ? "hourglass_top" : "travel_explore"
            label: mp.edFetching ? mp.tx("Buscando…", "Searching…") : mp.tx("Buscar en LRCLIB", "Search LRCLIB")
            enabled: !mp.edFetching
            primary: mp.edLyrics.trim() === ""
            onClicked: mp.edFetchLyrics()
        }
        PillBtn { mp: edLayer.mp; glyph: "upload_file"; label: mp.tx("Importar .lrc/.txt", "Import .lrc/.txt"); onClicked: mp.edImportLrc() }
        PillBtn {
            mp: edLayer.mp
            glyph: "graphic_eq"
            label: mp.tx("Editor de sincronización", "Sync editor")
            primary: edLyrTab.synced
            onClicked: mp.openLyricSync(mp.edPaths[0], mp.edLyricsDirty ? mp.edLyrics : "")
        }
        PillBtn {
            mp: edLayer.mp
            glyph: "more_time"
            label: mp.tx("Marcar tiempo", "Stamp time")
            enabled: edLyrTab.isPlayingThis
            onClicked: mp.stampLine(edLyrArea)
        }
        PillBtn {
            mp: edLayer.mp
            glyph: "timer_off"; label: mp.tx("Quitar tiempos", "Strip times")
            visible: edLyrTab.synced
            onClicked: { edLyrArea.text = mp.stripLrc(edLyrArea.text); }
        }
        PillBtn {
            mp: edLayer.mp
            glyph: "delete"; label: mp.tx("Borrar", "Clear"); danger: true
            visible: mp.edLyrics !== ""
            onClicked: edLyrArea.text = ""
        }
    }
    Rectangle {
        id: edLyrBox
        anchors.top: edLyrTools.bottom; anchors.topMargin: mp.px(10)
        anchors.bottom: edLyrOpts.top; anchors.bottomMargin: mp.px(10)
        width: parent.width
        radius: mp.rc(mp.px(18))
        color: mp.bgField
        border.width: edLyrArea.activeFocus ? 1 : 0
        border.color: mp.ga(mp.cPrimary, 0.6)
        Flickable {
            RcUi.RoundClip { target: edLyrFlick }
            id: edLyrFlick
            anchors.fill: parent
            anchors.margins: mp.px(4)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentHeight: edLyrArea.implicitHeight
            ScrollBar.vertical: AppScrollBar {}
            TextArea.flickable: TextArea {
                id: edLyrArea
                property bool loading: false
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                color: mp.cOnSurface
                selectionColor: mp.ga(mp.cPrimary, 0.45)
                selectedTextColor: mp.cOnSurface
                font.family: mp.fontB
                font.pixelSize: mp.px(14)
                leftPadding: mp.px(14); rightPadding: mp.px(14); topPadding: mp.px(12); bottomPadding: mp.px(12)
                placeholderText: mp.tx("Escribe o pega la letra aquí.\nPara letra sincronizada usa el formato LRC:  [01:23.45] texto de la línea", "Type or paste the lyrics here.\nFor synced lyrics use LRC format:  [01:23.45] line text")
                placeholderTextColor: mp.cMuted
                background: Item {}
                onTextChanged: if (!loading) { mp.edLyrics = text; mp.edLyricsDirty = true; }
                Connections {
                    target: mp
                    function onEdRevChanged() { edLyrArea.loading = true; edLyrArea.text = mp.edLyrics; edLyrArea.loading = false; }
                }
            }
        }
    }
    Row {
        id: edLyrOpts
        anchors.bottom: parent.bottom
        width: parent.width
        spacing: mp.px(10)
        height: mp.px(30)
        Toggle { mp: edLayer.mp; anchors.verticalCenter: parent.verticalCenter; checked: mp.edLrcSidecar; onToggled: mp.edLrcSidecar = !mp.edLrcSidecar }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: mp.tx("Guardar también como archivo .lrc junto a la canción", "Also save as a .lrc file next to the song")
            font.family: mp.fontB; font.pixelSize: mp.px(12); color: mp.cOnSurfVar
        }
        Item { width: mp.px(8); height: 1 }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: edLyrTab.synced ? "●  " + mp.tx("Sincronizada (LRC)", "Synced (LRC)") : (mp.edLyrics.trim() ? "○  " + mp.tx("Sin tiempos", "No timestamps") : "")
            font.family: mp.fontB; font.pixelSize: mp.px(12); font.weight: Font.Medium
            color: edLyrTab.synced ? mp.cPrimary : mp.cMuted
        }
    }
}
