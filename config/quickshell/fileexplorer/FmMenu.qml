import QtQuick
import "../appkit"
import "../ui" as RcUi

Item {
    property alias menuCol: menuCol
    required property var fm
    anchors.fill: parent
    visible: fm.menuOpen
    z: 60
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: { fm.menuOpen = false; fm.refocus(); }
        onWheel: (w) => { fm.menuOpen = false; }
    }
    Rectangle {
        id: menuBox
        width: Math.max(fm.px(230), menuCol.implicitW + 24)
        height: menuCol.height + 12
        x: Math.max(6, Math.min(fm.menuX, fm.rootBg.width - width - 6))
        y: fm.menuY + height <= fm.rootBg.height - 6 ? fm.menuY : Math.max(6, fm.menuY - height)
        radius: fm.rc(18)
        color: fm.bgPop
        border.width: 1
        border.color: fm.lineCol
        scale: fm.menuOpen ? 1 : 0.94
        opacity: fm.menuOpen ? 1 : 0
        transformOrigin: Item.TopLeft
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 120 } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Column {
            id: menuCol
            x: 6
            y: 6
            width: menuBox.width - 12
            property real implicitW: 0
            Repeater {
                model: fm.menuItems
                delegate: Item {
                    id: mi
                    required property var modelData
                    width: menuCol.width
                    height: modelData.sep ? 9 : fm.px(33)
                    Component.onCompleted: if (!modelData.sep) menuCol.implicitW = Math.max(menuCol.implicitW, miTxt.implicitWidth + miKey.implicitWidth + fm.px(80))
                    Rectangle {
                        visible: !!mi.modelData.sep
                        anchors.centerIn: parent
                        width: parent.width - 16
                        height: 1
                        color: fm.lineCol
                    }
                    Rectangle {
                        visible: !mi.modelData.sep
                        anchors.fill: parent
                        radius: fm.rc(11)
                        opacity: mi.modelData.disabled ? 0.4 : 1
                        color: miHov.hovered && !mi.modelData.disabled ? (mi.modelData.danger ? fm.ga(fm.cError, 0.14) : fm.hovCol) : "transparent"
                        Glyph {
                            id: miIco
                            x: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: mi.modelData.icon || ""
                            size: fm.px(17)
                            color: mi.modelData.danger ? fm.cError : fm.cOnSurfVar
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
                            font.family: fm.fontB
                            font.pixelSize: fm.px(12.5)
                            font.weight: Font.Medium
                            color: mi.modelData.danger ? fm.cError : fm.cOnSurface
                        }
                        Text {
                            id: miKey
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: mi.modelData.key || ""
                            font.family: fm.fontB
                            font.pixelSize: fm.px(10.5)
                            color: fm.cMuted
                        }
                        HoverHandler { id: miHov; enabled: !mi.modelData.disabled; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            enabled: !mi.modelData.disabled
                            onClicked: fm.runMenu(mi.modelData)
                        }
                    }
                }
            }
        }
    }
}
