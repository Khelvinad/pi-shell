import QtQuick
import "../appkit"
import "../ui" as RcUi

Rectangle {
    id: toastBox
    required property var fm
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: fm.toastText !== "" ? 22 : -height
    Behavior on anchors.bottomMargin { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    opacity: fm.toastText !== "" ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 200 } }
    z: 30
    width: Math.min(fm.rootBg.width - 80, toastRow.implicitWidth + 32)
    height: toastRow.height + 20
    radius: fm.rc(height > 52 ? 20 : height / 2)
    color: fm.bgPop
    border.width: 1
    border.color: fm.toastErr ? fm.ga(fm.cError, 0.5) : fm.lineCol
    Row {
        id: toastRow
        anchors.centerIn: parent
        spacing: 10
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: fm.toastErr ? "error" : "check_circle"
            size: fm.px(18)
            color: fm.toastErr ? fm.cError : fm.cPrimary
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, Math.min(fm.px(560), fm.rootBg.width - 140))
            text: fm.toastText
            wrapMode: Text.Wrap
            maximumLineCount: 6
            elide: Text.ElideRight; RcUi.Marquee {}
            font.family: fm.fontB
            font.pixelSize: fm.px(12.5)
            color: fm.cOnSurface
        }
    }
    MouseArea { anchors.fill: parent; onClicked: fm.toastText = "" }
}
