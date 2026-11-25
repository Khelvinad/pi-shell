import QtQuick
import "../ui" as RcUi

Item {
    id: ppTop
    required property var mp
    required property var playerPage
    width: parent.width
    height: mp.topH
    IconBtn {
        id: ppClose
        mp: playerPage.mp
        x: mp.px(20)
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: mp.px(40); implicitHeight: mp.px(40); radius: mp.rc(mp.px(20)); gsize: mp.px(26)
        glyph: "keyboard_arrow_down"
        tip: mp.tx("Cerrar (Ctrl+L)", "Close (Ctrl+L)")
        onClicked: mp.playerOpen = false
    }
    Column {
        anchors.centerIn: parent
        width: parent.width - mp.px(220)
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: mp.tx("REPRODUCIENDO", "NOW PLAYING")
            font.family: mp.fontB; font.pixelSize: mp.px(11); font.weight: Font.DemiBold; font.letterSpacing: 0.8
            color: mp.cMuted
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: mp.queueLabel !== ""
            text: mp.queueLabel
            elide: Text.ElideRight; RcUi.Marquee {}
            font.family: mp.fontB; font.pixelSize: mp.px(14); font.weight: Font.Medium
            color: mp.cOnSurfVar
        }
    }
    IconBtn {
        id: ppMore
        mp: playerPage.mp
        anchors.right: parent.right; anchors.rightMargin: mp.px(20)
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: mp.px(40); implicitHeight: mp.px(40); radius: mp.rc(mp.px(20)); gsize: mp.px(22)
        visible: !!mp.cur
        glyph: "more_vert"
        tip: mp.tx("Más opciones", "More options")
        onClicked: { var g = mapToItem(mp.rootBg, 0, height + 4); mp.trackMenu(mp.cur, g.x - mp.px(200), g.y); }
    }
}
