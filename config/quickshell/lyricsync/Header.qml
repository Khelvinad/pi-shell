import QtQuick
import "../appkit"
import "../ui" as RcUi

Item {
    id: head
    required property var ls
    x: ls.px(20); width: parent.width - ls.px(40)
    height: ls.headH
    Rectangle {
        id: headIco
        anchors.verticalCenter: parent.verticalCenter
        width: ls.px(40); height: width; radius: ls.rc(width / 2)
        color: ls.ga(ls.cPri, 0.18)
        Glyph { anchors.centerIn: parent; text: "graphic_eq"; size: ls.px(21); color: ls.cPri }
    }
    Column {
        anchors.left: headIco.right; anchors.leftMargin: ls.px(12)
        anchors.right: headBtns.left; anchors.rightMargin: ls.px(12)
        anchors.verticalCenter: parent.verticalCenter
        Text {
            width: parent.width; elide: Text.ElideRight; RcUi.Marquee {}
            text: ls.tx("Sincronizar letra", "Sync lyrics") + (ls.dirty ? "  •" : "")
            font.family: ls.fA; font.pixelSize: ls.px(17); font.weight: Font.DemiBold
            color: ls.cText
        }
        Text {
            width: parent.width; elide: Text.ElideRight; RcUi.Marquee {}
            text: {
                if (!ls.info) return ls.mp ? ls.mp.baseName(ls.path) : "";
                var tg = ls.info.tags || {};
                return [tg.title || (ls.mp ? ls.mp.baseName(ls.path) : ""), tg.artist].filter(Boolean).join(" — ");
            }
            font.family: ls.fB; font.pixelSize: ls.px(11.5); color: ls.cMuted
        }
    }
    Row {
        id: headBtns
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: ls.px(6)
        MiniSeg {
            anchors.verticalCenter: parent.verticalCenter
            visible: ls.hasTag && ls.hasLrc
            current: ls.src
            options: [{ value: "tag", label: ls.tx("Integrada", "Embedded"), tip: ls.tx("Editar la letra guardada dentro del archivo", "Edit the lyrics stored inside the file") },
                      { value: "lrc", label: ".lrc", tip: ls.tx("Editar el archivo .lrc de al lado", "Edit the .lrc file next to it") }]
            onPicked: (v) => ls.switchSource(v)
        }
        Pill { anchors.verticalCenter: parent.verticalCenter; glyph: "upload_file"; label: ls.tx("Importar", "Import"); tip: ls.tx("Reemplazar con un .lrc / .txt (también puedes soltarlo aquí)", "Replace with a .lrc / .txt (you can also drop it here)"); onClicked: ls.importFile() }
        Pill { anchors.verticalCenter: parent.verticalCenter; glyph: ls.fetching ? "hourglass_top" : "travel_explore"; label: "LRCLIB"; enabled: !ls.fetching; tip: ls.tx("Buscar otra letra en LRCLIB", "Search other lyrics on LRCLIB"); onClicked: ls.fetchOnline() }
        Item { width: ls.px(6); height: 1 }
        Btn { glyph: "undo"; enabled: ls.hist.length > 0; tip: ls.tx("Deshacer (Ctrl+Z)", "Undo (Ctrl+Z)"); onClicked: ls.undo() }
        Btn { glyph: "redo"; enabled: ls.fut.length > 0; tip: ls.tx("Rehacer (Ctrl+Y)", "Redo (Ctrl+Y)"); onClicked: ls.redo() }
        Btn { glyph: "close"; enabled: !ls.saving; tip: ls.tx("Cerrar (Esc)", "Close (Esc)"); onClicked: ls.requestClose() }
    }
}
