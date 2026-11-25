pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import "../appkit"
import "../ui" as RcUi

Rectangle {
    id: mp
    readonly property var ed: Window.window
    property var items: []
    property bool shown: false
    property int level: 0
    height: mpCol.height + 12
    radius: ed.rc(18)
    color: ed.bgPop
    border.width: 1
    border.color: ed.lineCol
    visible: opacity > 0.01
    scale: shown ? 1 : 0.94
    opacity: shown ? 1 : 0
    transformOrigin: Item.TopLeft
    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 120 } }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    Column {
        id: mpCol
        x: 6
        y: 6
        width: mp.width - 12
        Repeater {
            model: mp.items
            delegate: Item {
                id: mi
                required property var modelData
                readonly property bool subShown: ed.subOpen && ed.subOwner === mi
                width: mpCol.width
                height: modelData.sep ? 9 : ed.px(33)
                Rectangle {
                    visible: !!mi.modelData.sep
                    anchors.centerIn: parent
                    width: parent.width - 16
                    height: 1
                    color: ed.lineCol
                }
                Rectangle {
                    visible: !mi.modelData.sep
                    anchors.fill: parent
                    radius: ed.rc(11)
                    opacity: mi.modelData.disabled ? 0.4 : 1
                    color: (miHov.hovered || mi.subShown) && !mi.modelData.disabled ? (mi.modelData.danger ? ed.ga(ed.cError, 0.14) : ed.hovCol) : "transparent"
                    Glyph {
                        id: miIco
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: mi.modelData.icon || ""
                        size: ed.px(17)
                        color: mi.modelData.danger ? ed.cError : ed.cOnSurfVar
                    }
                    Text {
                        id: miTxt
                        anchors.left: miIco.right
                        anchors.leftMargin: 10
                        anchors.right: miKey.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: mi.modelData.label || ""
                        elide: Text.ElideRight; RcUi.Marquee {}
                        font.family: ed.fontB
                        font.pixelSize: ed.px(12.5)
                        font.weight: Font.Medium
                        color: mi.modelData.danger ? ed.cError : ed.cOnSurface
                    }
                    Text {
                        id: miKey
                        anchors.right: miArrow.visible ? miArrow.left : parent.right
                        anchors.rightMargin: miArrow.visible ? 2 : 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, ed.px(190))
                        elide: Text.ElideMiddle; RcUi.Marquee {}
                        text: mi.modelData.key || ""
                        font.family: ed.fontB
                        font.pixelSize: ed.px(10.5)
                        color: ed.cMuted
                    }
                    Glyph {
                        id: miArrow
                        visible: !!mi.modelData.sub
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        text: "chevron_right"
                        size: ed.px(17)
                        color: ed.cMuted
                    }
                    HoverHandler {
                        id: miHov
                        enabled: !mi.modelData.disabled
                        cursorShape: Qt.PointingHandCursor
                        onHoveredChanged: {
                            if (!hovered || mp.level !== 0) return;
                            if (mi.modelData.sub) ed.openSub(mi.modelData.sub, mi);
                            else { ed.subOpen = false; ed.subOwner = null; }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: !mi.modelData.disabled
                        onClicked: {
                            if (mi.modelData.sub) ed.openSub(mi.modelData.sub, mi);
                            else ed.runMenu(mi.modelData);
                        }
                    }
                }
            }
        }
    }
}
