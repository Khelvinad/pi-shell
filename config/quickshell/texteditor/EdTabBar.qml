pragma ComponentBehavior: Bound
import QtQuick
import "../ui" as RcUi
import "../appkit"

Item {
    id: tabBar
    property alias tabStrip: tabStrip
    required property var ed
    anchors.top: ed.header.bottom
    x: ed.px(10)
    width: parent.width - 2 * x
    height: ed.px(38)

    ListView {
        RcUi.RoundClip { target: tabStrip }
        id: tabStrip
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.min(parent.width - addTab.width - 4, contentWidth)
        orientation: ListView.Horizontal
        interactive: false
        clip: true
        spacing: 0
        model: ed.docs
        boundsBehavior: Flickable.StopAtBounds
        readonly property real tabW: Math.max(ed.px(110), Math.min(ed.px(232), (tabBar.width - addTab.width - 8) / Math.max(1, count)))
        WheelHandler {
            onWheel: (w) => {
                var dx = (w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x) / 120 * ed.px(90);
                tabStrip.contentX = Math.max(0, Math.min(tabStrip.contentWidth - tabStrip.width, tabStrip.contentX - dx));
            }
        }
        delegate: Item {
            id: td
            required property int index
            required property var modelData
            readonly property var doc: modelData
            readonly property bool cur: index === ed.curIdx
            readonly property bool nextIsCur: index + 1 === ed.curIdx
            width: tabStrip.tabW
            height: tabStrip.height
            z: cur ? 2 : 1

            Rectangle {
                anchors.fill: parent
                anchors.bottomMargin: td.cur ? -1 : 4
                anchors.topMargin: td.cur ? 0 : 3
                anchors.leftMargin: td.cur ? 0 : 2
                anchors.rightMargin: td.cur ? 0 : 2
                topLeftRadius: ed.rc(12)
                topRightRadius: ed.rc(12)
                bottomLeftRadius: ed.rc(td.cur ? 0 : 10)
                bottomRightRadius: ed.rc(td.cur ? 0 : 10)
                color: td.cur ? ed.bgEditor : (tdHov.hovered ? ed.hovCol : "transparent")
                Behavior on color { ColorAnimation { duration: ed.themeSwitching ? 0 : 160; easing.type: Easing.OutCubic } }
            }
            Rectangle {
                visible: !td.cur && !td.nextIsCur && td.index < ed.docs.length - 1 && !tdHov.hovered
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -1
                width: 1
                height: parent.height * 0.42
                color: ed.lineCol
            }
            Glyph {
                id: tdIco
                x: ed.px(12)
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: td.cur ? 0 : -1
                text: td.doc.loading ? "hourglass_empty" : td.doc.untitled ? "edit_document" : ed.fileIcon(td.doc.path)
                size: ed.px(15)
                color: td.cur ? ed.cPrimary : ed.cMuted
            }
            Text {
                anchors.left: tdIco.right
                anchors.leftMargin: 7
                anchors.right: tdClose.left
                anchors.rightMargin: 4
                anchors.verticalCenter: tdIco.verticalCenter
                text: td.doc.title
                elide: Text.ElideRight; RcUi.Marquee {}
                font.family: ed.fontB
                font.pixelSize: ed.px(12.5)
                font.weight: td.cur ? Font.DemiBold : Font.Medium
                font.italic: td.doc.isNew || td.doc.missing
                color: td.cur ? ed.cOnSurface : ed.cOnSurfVar
            }
            HoverHandler {
                id: tdHov
                onHoveredChanged: {
                    if (hovered) ed.showTip(td.doc.untitled ? td.doc.title : ed.prettyPath(td.doc.path) + (td.doc.dirty ? ed.tx("  ·  sin guardar", "  ·  unsaved") : ""), td);
                    else ed.hideTip(td);
                }
            }
            MouseArea {
                id: tdMa
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                property real pressX: 0
                property bool dragging: false
                onPressed: (m) => {
                    ed.hideTip(td);
                    pressX = m.x; dragging = false;
                    if (m.button === Qt.LeftButton) ed.activate(td.index);
                }
                onPositionChanged: (m) => {
                    if (!(m.buttons & Qt.LeftButton)) return;
                    if (!dragging && Math.abs(m.x - pressX) > 8) dragging = true;
                    if (!dragging) return;
                    var gx = mapToItem(tabStrip.contentItem, m.x, 0).x;
                    var to = Math.floor(gx / tabStrip.tabW);
                    if (to !== td.index) ed.moveTab(td.index, to);
                }
                onClicked: (m) => {
                    if (m.button === Qt.MiddleButton) ed.closeDoc(td.doc, null);
                    else if (m.button === Qt.RightButton) { var g = mapToItem(ed.rootBg, m.x, m.y); ed.tabMenu(td.doc, g.x, g.y); }
                }
            }
            Rectangle {
                id: tdClose
                anchors.right: parent.right
                anchors.rightMargin: ed.px(7)
                anchors.verticalCenter: tdIco.verticalCenter
                width: ed.px(22)
                height: width
                radius: ed.rc(width / 2)
                readonly property bool showX: tdHov.hovered || (td.cur && !td.doc.dirty)
                color: tdcHov.hovered ? ed.ga(ed.cOnSurfVar, 0.16) : "transparent"
                Behavior on color { ColorAnimation { duration: ed.themeSwitching ? 0 : 140 } }
                Rectangle {
                    visible: td.doc.dirty && !tdClose.showX
                    anchors.centerIn: parent
                    width: ed.px(8)
                    height: width
                    radius: ed.rc(width / 2)
                    color: td.cur ? ed.cPrimary : ed.cOnSurfVar
                }
                Glyph {
                    visible: tdClose.showX
                    anchors.centerIn: parent
                    text: "close"
                    size: ed.px(14)
                    color: tdcHov.hovered ? ed.cOnSurface : ed.cOnSurfVar
                }
                HoverHandler { id: tdcHov; cursorShape: Qt.PointingHandCursor }
                MouseArea { anchors.fill: parent; onClicked: ed.closeDoc(td.doc, null) }
            }
        }
    }
    AppIconBtn {
        id: addTab
        anchors.left: tabStrip.right
        anchors.leftMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -1
        width: ed.px(30)
        height: ed.px(30)
        glyph: "add"
        tip: ed.tx("Nueva pestaña (Ctrl+T)", "New tab (Ctrl+T)")
        onClicked: ed.newTab()
    }
    MouseArea {
        anchors.left: addTab.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        onDoubleClicked: ed.newTab()
    }
}
