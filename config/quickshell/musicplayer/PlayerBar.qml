import QtQuick
import "../ui" as RcUi

Rectangle {
    id: playerBar
    required property var mp
    opacity: mp.uiVis
    visible: mp.uiVis > 0.01
    anchors.bottom: parent.bottom
    width: parent.width
    height: mp.barH
    z: 60
    color: "transparent"
    WaveBar {
        id: barWave
        mp: playerBar.mp
        x: mp.px(20)
        y: mp.px(2)
        width: parent.width - mp.px(40)
        height: mp.px(28)
        compact: true
        z: 3
    }
    Controls {
        id: barCtl
        mp: playerBar.mp
        extras: false
        x: mp.px(16)
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: mp.px(12)
    }
    Text {
        id: barTime
        anchors.left: barCtl.right; anchors.leftMargin: mp.px(14)
        anchors.verticalCenter: barCtl.verticalCenter
        width: mp.px(84)
        text: mp.cur ? mp.fmtTime(mp.posSec) + " / " + mp.fmtTime(mp.durSec) : ""
        font.family: mp.fontB; font.pixelSize: mp.px(12)
        color: mp.cMuted
    }
    Item {
        id: barInfo
        anchors.left: barTime.right; anchors.leftMargin: mp.px(10)
        anchors.right: barRight.left; anchors.rightMargin: mp.px(14)
        anchors.verticalCenter: barCtl.verticalCenter
        height: mp.px(56)
        Cover {
            id: barArt
            mp: playerBar.mp
            anchors.verticalCenter: parent.verticalCenter
            width: mp.px(56); height: width; r: mp.px(16)
            src: mp.cur ? mp.cur.art : ""
        }
        Column {
            anchors.left: barArt.right; anchors.leftMargin: mp.px(12)
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            Text {
                width: parent.width
                text: mp.cur ? mp.cur.t : mp.tx("Nada sonando", "Nothing playing")
                elide: Text.ElideRight; RcUi.Marquee {}
                font.family: mp.fontA; font.pixelSize: mp.px(16); font.weight: Font.DemiBold
                color: mp.cOnSurface
            }
            Text {
                width: parent.width
                text: mp.cur ? mp.artistOf(mp.cur) + (mp.cur.al ? "  ·  " + mp.cur.al : "") : mp.tx("Elige una canción para empezar", "Pick a song to start")
                elide: Text.ElideRight; RcUi.Marquee {}
                font.family: mp.fontB; font.pixelSize: mp.px(12)
                color: mp.cOnSurfVar
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: mp.playerOpen = !mp.playerOpen
        }
    }
    Row {
        id: barRight
        anchors.right: parent.right; anchors.rightMargin: mp.px(14)
        anchors.verticalCenter: barCtl.verticalCenter
        spacing: mp.px(2)
        VolumeRow {
            mp: playerBar.mp
            collapsible: mp.width < mp.px(1180)
            anchors.verticalCenter: parent.verticalCenter
        }
        IconBtn {
            mp: playerBar.mp
            anchors.verticalCenter: parent.verticalCenter
            glyph: mp.repeatMode === "one" ? "repeat_one" : "repeat"
            active: mp.repeatMode !== "off"
            tip: mp.repeatMode === "off" ? mp.tx("Repetir: no (Ctrl+R)", "Repeat: off (Ctrl+R)")
               : mp.repeatMode === "all" ? mp.tx("Repetir: todo", "Repeat: all") : mp.tx("Repetir: una", "Repeat: one")
            onClicked: mp.cycleRepeat()
        }
        IconBtn {
            mp: playerBar.mp
            anchors.verticalCenter: parent.verticalCenter
            glyph: "shuffle"
            active: mp.shuffle
            tip: mp.tx("Aleatorio (Ctrl+S)", "Shuffle (Ctrl+S)")
            onClicked: mp.toggleShuffle()
        }
        IconBtn {
            mp: playerBar.mp
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: mp.px(38); implicitHeight: mp.px(38); radius: mp.rc(mp.px(19)); gsize: mp.px(24)
            glyph: mp.playerOpen ? "keyboard_arrow_down" : "keyboard_arrow_up"
            tip: mp.tx("Pantalla de reproducción (Ctrl+L)", "Now playing (Ctrl+L)")
            onClicked: mp.playerOpen = !mp.playerOpen
        }
    }
}
