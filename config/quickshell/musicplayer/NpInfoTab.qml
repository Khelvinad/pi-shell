import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Flickable {
    RcUi.RoundClip { target: infoFlick }
    id: infoFlick
    required property var mp
    required property var playerPage
    anchors.fill: parent
    visible: mp.panelTab === "info"
    clip: true
    interactive: false
    contentHeight: infoCol.height + mp.px(12)
    boundsBehavior: Flickable.StopAtBounds
    Column {
        id: infoCol
        x: mp.px(12)
        width: infoFlick.width - mp.px(24)
        spacing: mp.px(6)
        Repeater {
            model: {
                var d = mp.curInfo, t = mp.cur;
                if (!d || !t) return [];
                var tg = d.tags;
                var rows = [
                    [mp.tx("Título", "Title"), tg.title], [mp.tx("Artista", "Artist"), tg.artist],
                    [mp.tx("Álbum", "Album"), tg.album], [mp.tx("Artista del álbum", "Album artist"), tg.albumartist],
                    [mp.tx("Pista", "Track"), tg.track ? tg.track + (tg.tracktotal ? " / " + tg.tracktotal : "") : ""],
                    [mp.tx("Disco", "Disc"), tg.disc ? tg.disc + (tg.disctotal ? " / " + tg.disctotal : "") : ""],
                    [mp.tx("Año", "Year"), tg.year], [mp.tx("Género", "Genre"), tg.genre],
                    [mp.tx("Compositor", "Composer"), tg.composer],
                    [mp.tx("Formato", "Format"), d.format + (d.bitrate ? "  ·  " + d.bitrate + " kbps" : "")],
                    [mp.tx("Duración", "Duration"), mp.fmtTime(d.duration)], [mp.tx("Tamaño", "Size"), mp.fmtSize(d.size)],
                    [mp.tx("Ubicación", "Location"), mp.prettyPath(d.path)]
                ];
                return rows.filter(function (r) { return !!r[1]; });
            }
            delegate: Column {
                required property var modelData
                width: infoCol.width
                Text { text: modelData[0]; font.family: mp.fontB; font.pixelSize: mp.px(11); font.weight: Font.DemiBold; color: mp.cMuted }
                Text { width: parent.width; text: modelData[1]; wrapMode: Text.WrapAnywhere; font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cOnSurface }
            }
        }
        Item { width: 1; height: mp.px(4) }
        Flow {
            width: parent.width
            spacing: mp.px(6)
            visible: !!mp.curInfo
            PillBtn { mp: playerPage.mp; glyph: "edit"; label: mp.tx("Editar etiquetas", "Edit tags"); onClicked: mp.openEditor([mp.curPath], "tags") }
            PillBtn { mp: playerPage.mp; glyph: "folder_open"; label: mp.tx("Mostrar", "Show"); onClicked: mp.revealInFiles(mp.curPath) }
        }
        Text {
            visible: !mp.curInfo
            width: parent.width
            topPadding: mp.px(30)
            horizontalAlignment: Text.AlignHCenter
            text: mp.tx("Sin canción", "No song")
            font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cMuted
        }
    }
    ScrollBar.vertical: AppScrollBar {}
}
