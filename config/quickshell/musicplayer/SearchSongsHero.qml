import QtQuick

Item {
    required property var mp
    width: parent ? parent.width : 0
    height: mp.curItems.length ? mp.px(52) : 0
    visible: height > 0
    Text {
        x: mp.px(24); anchors.verticalCenter: parent.verticalCenter
        text: mp.songsLabel(mp.curItems.length)
        font.family: mp.fontA; font.pixelSize: mp.px(22); font.weight: Font.DemiBold
        color: mp.cOnSurface
    }
}
