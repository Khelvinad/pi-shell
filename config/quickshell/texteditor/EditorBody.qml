pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "../appkit"

Rectangle {
    id: body
    property alias welcome: welcome
    property alias resultsList: searchPanel.resultsList
    property alias findField: searchPanel.findField
    property alias docHost: docHost
    required property var ed
    anchors.top: ed.tabBar.bottom
    anchors.bottom: ed.statusBar.top
    x: ed.px(10)
    width: parent.width - 2 * x
    color: ed.bgEditor
    topLeftRadius: ed.rc(ed.curIdx === 0 ? 0 : 16)
    topRightRadius: ed.rc(16)
    bottomLeftRadius: ed.rc(16)
    bottomRightRadius: ed.rc(16)
    clip: true

    Item {
        id: docHost
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: searchPanel.visible ? searchPanel.left : parent.right
    }

    Welcome { id: welcome; ed: body.ed; body: body }

    SearchPanel { id: searchPanel; ed: body.ed }
}
