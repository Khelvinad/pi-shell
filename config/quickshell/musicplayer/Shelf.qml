import QtQuick
import QtQuick.Window
import "../ui" as RcUi

Column {
    id: sh
    property var mp: null
    property string title: ""
    property string sub: ""
    property alias model: shList.model
    property alias delegate: shList.delegate
    property real itemH: mp.cardH
    property real pad: mp.px(24)
    property bool showMore: false
    signal more()
    width: parent ? parent.width : 0
    visible: shList.count > 0
    function scrollBy(d) {
        shAnim.stop();
        shAnim.from = shList.contentX;
        shAnim.to = Math.max(0, Math.min(shList.contentWidth - shList.width, shList.contentX + d));
        shAnim.start();
    }
    Item {
        width: parent.width
        height: sh.sub !== "" ? mp.px(72) : mp.px(60)
        Column {
            anchors.left: parent.left; anchors.leftMargin: sh.pad
            anchors.right: shBtns.left; anchors.rightMargin: mp.px(12)
            anchors.verticalCenter: parent.verticalCenter
            spacing: mp.px(2)
            T {
                mp: sh.mp
                visible: sh.sub !== ""
                width: parent.width
                role: "labelLarge"
                emph: true
                text: sh.sub
                color: mp.cPrimary
                font.letterSpacing: 1.1
            }
            T {
                mp: sh.mp
                width: parent.width
                role: "titleLarge"
                emph: true
                text: sh.title
            }
        }
        Row {
            id: shBtns
            anchors.right: parent.right; anchors.rightMargin: sh.pad - mp.px(4)
            anchors.verticalCenter: parent.verticalCenter
            spacing: mp.px(4)
            PillBtn { mp: sh.mp; visible: sh.showMore; anchors.verticalCenter: parent.verticalCenter; variant: "text"; implicitHeight: mp.px(40); glyph: "arrow_forward"; label: mp.tx("Ver todo", "See all"); onClicked: sh.more() }
            IconBtn { mp: sh.mp; anchors.verticalCenter: parent.verticalCenter; variant: "tonal"; glyph: "chevron_left"; enabled: shList.contentX > 1; onClicked: sh.scrollBy(-shList.width * 0.8) }
            IconBtn { mp: sh.mp; anchors.verticalCenter: parent.verticalCenter; variant: "tonal"; glyph: "chevron_right"; enabled: shList.contentX < shList.contentWidth - shList.width - 1; onClicked: sh.scrollBy(shList.width * 0.8) }
        }
    }
    ListView {
        RcUi.RoundClip { target: shList }
        id: shList
        x: sh.pad - mp.px(8)
        width: parent.width - (sh.pad - mp.px(8)) * 2
        height: sh.itemH
        orientation: ListView.Horizontal
        clip: true
        spacing: 0
        boundsBehavior: Flickable.StopAtBounds
        NumberAnimation { id: shAnim; target: shList; property: "contentX"; duration: 260; easing.type: Easing.OutCubic }
    }
}
