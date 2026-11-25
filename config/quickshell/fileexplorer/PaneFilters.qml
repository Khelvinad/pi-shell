import QtQuick
import QtQuick.Layouts
import "../appkit"

Rectangle {
    required property var fm
    required property var pane
    Layout.fillWidth: true
    visible: pane.filtersOpen
    Layout.preferredHeight: filterFlow.height + 16
    radius: fm.rc(18)
    color: fm.bgCont
    Flow {
        id: filterFlow
        x: 12
        y: 8
        width: parent.width - 24
        spacing: 12
        Row {
            spacing: 8
            Text { anchors.verticalCenter: parent.verticalCenter; text: fm.tx("Tipo", "Type"); font.family: fm.fontB; font.pixelSize: fm.px(11); font.weight: Font.DemiBold; color: fm.cMuted }
            Seg {
                cellW: fm.px(36)
                current: pane.fType
                options: [
                    { value: "all", icon: "apps", tip: fm.tx("Todo", "All") },
                    { value: "dir", icon: "folder", tip: fm.tx("Carpetas", "Folders") },
                    { value: "image", icon: "image", tip: fm.tx("Imágenes", "Images") },
                    { value: "video", icon: "movie", tip: fm.tx("Vídeos", "Videos") },
                    { value: "audio", icon: "music_note", tip: "Audio" },
                    { value: "doc", icon: "description", tip: fm.tx("Documentos", "Documents") },
                    { value: "archive", icon: "folder_zip", tip: fm.tx("Comprimidos", "Archives") },
                    { value: "code", icon: "code", tip: fm.tx("Código", "Code") }
                ]
                onPicked: (v) => pane.fType = v
            }
        }
        Row {
            spacing: 8
            Text { anchors.verticalCenter: parent.verticalCenter; text: fm.tx("Modificado", "Modified"); font.family: fm.fontB; font.pixelSize: fm.px(11); font.weight: Font.DemiBold; color: fm.cMuted }
            Seg {
                cellW: fm.px(62)
                current: pane.fDate
                options: [
                    { value: "any", label: fm.tx("Siempre", "Any") },
                    { value: "today", label: fm.tx("Hoy", "Today") },
                    { value: "week", label: fm.tx("7 días", "7 days") },
                    { value: "month", label: fm.tx("30 días", "30 days") },
                    { value: "year", label: fm.tx("1 año", "1 year") }
                ]
                onPicked: (v) => pane.fDate = v
            }
        }
        Row {
            spacing: 8
            Text { anchors.verticalCenter: parent.verticalCenter; text: fm.tx("Tamaño", "Size"); font.family: fm.fontB; font.pixelSize: fm.px(11); font.weight: Font.DemiBold; color: fm.cMuted }
            Seg {
                cellW: fm.px(64)
                current: pane.fSize
                options: [
                    { value: "any", label: fm.tx("Todos", "Any") },
                    { value: "tiny", label: "< 1 MB" },
                    { value: "mid", label: "1–100 MB" },
                    { value: "big", label: "0.1–1 GB" },
                    { value: "huge", label: "> 1 GB" }
                ]
                onPicked: (v) => pane.fSize = v
            }
        }
        AppPillBtn {
            visible: pane.filterActive
            glyph: "filter_alt_off"
            label: fm.tx("Quitar filtros", "Clear filters")
            onClicked: pane.resetFilters()
        }
    }
}
