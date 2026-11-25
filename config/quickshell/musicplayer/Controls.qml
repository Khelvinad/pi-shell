import QtQuick
import QtQuick.Window

Row {
    id: ctl
    property var mp: null
    property bool big: false
    property bool extras: true
    spacing: big ? mp.px(10) : mp.px(8)
    readonly property real bs: big ? mp.px(56) : mp.px(40)
    IconBtn {
        mp: ctl.mp
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: ctl.bs; implicitHeight: ctl.bs; gsize: mp.px(22)
        visible: ctl.extras
        glyph: "shuffle"
        active: mp.shuffle
        tip: mp.tx("Aleatorio (Ctrl+S)", "Shuffle (Ctrl+S)")
        onClicked: mp.toggleShuffle()
    }
    IconBtn {
        mp: ctl.mp
        anchors.verticalCenter: parent.verticalCenter
        variant: "tonal"
        implicitWidth: ctl.bs; implicitHeight: ctl.bs; gsize: ctl.big ? mp.px(28) : mp.px(24)
        glyph: "skip_previous"
        enabled: mp.canPrev
        tip: mp.tx("Anterior (Ctrl+←)", "Previous (Ctrl+←)")
        onClicked: mp.prev()
    }
    PlayMorph {
        mp: ctl.mp
        anchors.verticalCenter: parent.verticalCenter
        h: ctl.big ? mp.px(72) : mp.px(56)
        onClicked: mp.togglePlay()
    }
    IconBtn {
        mp: ctl.mp
        anchors.verticalCenter: parent.verticalCenter
        variant: "tonal"
        implicitWidth: ctl.bs; implicitHeight: ctl.bs; gsize: ctl.big ? mp.px(28) : mp.px(24)
        glyph: "skip_next"
        enabled: mp.canNext
        tip: mp.tx("Siguiente (Ctrl+→)", "Next (Ctrl+→)")
        onClicked: mp.next(false)
    }
    IconBtn {
        mp: ctl.mp
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: ctl.bs; implicitHeight: ctl.bs; gsize: mp.px(22)
        visible: ctl.extras
        glyph: mp.repeatMode === "one" ? "repeat_one" : "repeat"
        active: mp.repeatMode !== "off"
        tip: mp.repeatMode === "off" ? mp.tx("Repetir: no (Ctrl+R)", "Repeat: off (Ctrl+R)")
           : mp.repeatMode === "all" ? mp.tx("Repetir: todo", "Repeat: all") : mp.tx("Repetir: una", "Repeat: one")
        onClicked: mp.cycleRepeat()
    }
}
