pragma ComponentBehavior: Bound
import QtQuick
import "../appkit"
import "../ui" as RcUi

Rectangle {
    id: toastBox
    required property var ed
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: ed.toastText !== "" ? ed.px(44) : -height
    Behavior on anchors.bottomMargin { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    opacity: ed.toastText !== "" ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 200 } }
    z: 30
    width: Math.min(ed.rootBg.width - 80, toastRow.implicitWidth + 32)
    height: toastRow.height + 20
    radius: ed.rc(height > 52 ? 20 : height / 2)
    color: ed.bgPop
    border.width: 1
    border.color: ed.toastErr ? ed.ga(ed.cError, 0.5) : ed.lineCol
    Row {
        id: toastRow
        anchors.centerIn: parent
        spacing: 10
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: ed.toastErr ? "error" : "check_circle"
            size: ed.px(18)
            color: ed.toastErr ? ed.cError : ed.cPrimary
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, Math.min(ed.px(560), ed.rootBg.width - 140))
            text: ed.toastText
            wrapMode: Text.Wrap
            maximumLineCount: 6
            elide: Text.ElideRight; RcUi.Marquee {}
            font.family: ed.fontB
            font.pixelSize: ed.px(12.5)
            color: ed.cOnSurface
        }
    }
    MouseArea { anchors.fill: parent; onClicked: ed.toastText = "" }
}
