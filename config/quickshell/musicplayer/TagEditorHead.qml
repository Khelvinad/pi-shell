import QtQuick
import "../appkit"
import "../ui" as RcUi

Item {
    id: edHead
    required property var mp
    required property var edLayer
    x: mp.px(22); y: mp.px(18)
    width: parent.width - mp.px(44)
    height: mp.px(44)
    Rectangle {
        id: edIco
        anchors.verticalCenter: parent.verticalCenter
        width: mp.px(40); height: width; radius: mp.rc(width / 2)
        color: mp.ga(mp.cPrimary, 0.18)
        Glyph { anchors.centerIn: parent; text: mp.edMode === "album" ? "library_music" : "edit"; size: mp.px(20); color: mp.cPrimary }
    }
    Column {
        anchors.left: edIco.right; anchors.leftMargin: mp.px(12)
        anchors.right: edTabs.left; anchors.rightMargin: mp.px(12)
        anchors.verticalCenter: parent.verticalCenter
        Text {
            width: parent.width
            elide: Text.ElideRight; RcUi.Marquee {}
            text: mp.edMode === "album" ? mp.tx("Álbum", "Album") + " · " + mp.songsLabel(mp.edPaths.length)
                : mp.edMulti ? mp.tx("Editar ", "Edit ") + mp.songsLabel(mp.edPaths.length)
                : mp.tx("Editar etiquetas", "Edit tags")
            font.family: mp.fontA; font.pixelSize: mp.px(17); font.weight: Font.DemiBold
            color: mp.cOnSurface
        }
        Text {
            width: parent.width
            elide: Text.ElideMiddle; RcUi.Marquee {}
            text: mp.edMulti ? mp.tx("Solo se cambian los campos que modifiques", "Only the fields you change are written")
                             : (mp.edPaths.length ? mp.baseName(mp.edPaths[0]) : "")
            font.family: mp.fontB; font.pixelSize: mp.px(12); color: mp.cMuted
        }
    }
    Seg {
        id: edTabs
        mp: edLayer.mp
        anchors.right: edCloseBtn.left; anchors.rightMargin: mp.px(10)
        anchors.verticalCenter: parent.verticalCenter
        visible: !mp.edMulti
        cellW: mp.px(124)
        current: mp.edTab
        options: [
            { value: "info", label: mp.tx("Detalles", "Details"), icon: "sell" },
            { value: "lyrics", label: mp.tx("Letra", "Lyrics"), icon: "lyrics" }
        ]
        onPicked: (v) => mp.edTab = v
    }
    IconBtn {
        id: edCloseBtn
        mp: edLayer.mp
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        glyph: "close"
        enabled: !mp.edSaving
        onClicked: mp.edOpen = false
    }
}
