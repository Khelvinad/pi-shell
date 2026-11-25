import QtQuick

Rectangle {
    required property var fm
    z: 90
    visible: fm.tipShown && fm.tipText !== ""
    x: Math.max(6, Math.min(fm.rootBg.width - width - 6, fm.tipX - width / 2))
    y: fm.tipY + height > fm.rootBg.height - 6 ? fm.tipY - height - 40 : fm.tipY
    width: tipT.implicitWidth + 20
    height: tipT.implicitHeight + 10
    radius: fm.rc(height / 2)
    color: fm.cSurfPop
    Text {
        id: tipT
        anchors.centerIn: parent
        text: fm.tipText
        font.family: fm.fontB
        font.pixelSize: fm.px(11.5)
        color: fm.cOnSurface
    }
}
