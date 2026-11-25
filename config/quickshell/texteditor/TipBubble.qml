pragma ComponentBehavior: Bound
import QtQuick
import "../ui" as RcUi

Rectangle {
    required property var ed
    z: 90
    visible: ed.tipShown && ed.tipText !== ""
    x: Math.max(6, Math.min(ed.rootBg.width - width - 6, ed.tipX - width / 2))
    y: ed.tipY + height > ed.rootBg.height - 6 ? ed.tipY - height - 40 : ed.tipY
    width: Math.min(tipT.implicitWidth + 20, ed.rootBg.width - 12)
    height: tipT.implicitHeight + 10
    radius: ed.rc(height / 2)
    color: ed.cSurfPop
    Text {
        id: tipT
        anchors.centerIn: parent
        width: Math.min(implicitWidth, ed.rootBg.width - 32)
        elide: Text.ElideMiddle; RcUi.Marquee {}
        text: ed.tipText
        font.family: ed.fontB
        font.pixelSize: ed.px(11.5)
        color: ed.cOnSurface
    }
}
