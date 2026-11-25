import QtQuick
import "../ui" as RcUi

Rectangle {
    required property var gal
    visible: gal.toastText !== ""
    z: 99
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: gal.px(92)
    height: gal.px(40)
    width: Math.min(parent.width - gal.px(40), toastT.implicitWidth + gal.px(36))
    radius: gal.rc(height / 2)
    color: gal.toastErr ? gal.cError : gal.cOnSurface
    Text {
        id: toastT
        anchors.centerIn: parent
        width: parent.width - gal.px(28)
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight; RcUi.Marquee {}
        text: gal.toastText
        font.family: gal.fontB; font.pixelSize: gal.px(13); font.weight: Font.Medium
        color: gal.toastErr ? Qt.darker(gal.cError, 3.2) : gal.cSurface
    }
}
