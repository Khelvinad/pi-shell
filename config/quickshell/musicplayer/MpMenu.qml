import QtQuick
import "../appkit"

Item {
    id: menuLayer
    property alias menuCol: menuCol
    required property var mp
    anchors.fill: parent
    z: 140
    Spring { mp: menuLayer.mp; id: mnO; token: "spatialFast"; eps: 0.002; target: mp.menuOpen ? 1 : 0 }
    Spring { mp: menuLayer.mp; id: mnF; token: "effectsFast"; target: mp.menuOpen ? 1 : 0 }
    visible: mnF.value > 0.01
    MouseArea {
        anchors.fill: parent
        enabled: mp.menuOpen
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: { mp.menuOpen = false; mp.refocus(); }
        onWheel: (w) => { mp.menuOpen = false; }
    }
    Item {
        id: menuBox
        readonly property bool up: mp.menuY + height > menuLayer.height - 6
        width: Math.max(mp.px(240), menuCol.implicitW)
        height: menuCol.height
        x: Math.max(6, Math.min(mp.menuX, menuLayer.width - width - 6))
        y: !up ? mp.menuY : Math.max(6, mp.menuY - height)
        opacity: Math.min(1, Math.max(0, mnF.value))
        enabled: mp.menuOpen
        transform: Scale {
            origin.x: 0
            origin.y: menuBox.up ? menuBox.height : 0
            xScale: 0.9 + 0.1 * mnO.value
            yScale: 0.55 + 0.45 * mnO.value
        }
        Rectangle { y: 4; width: parent.width; height: parent.height; radius: mp.rc(mp.px(16)); color: mp.ga("#000000", mp.light ? 0.15 : 0.45) }
        Rectangle { anchors.fill: parent; radius: mp.rc(mp.px(16)); color: mp.m3Lowest }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Column {
            id: menuCol
            width: parent.width
            spacing: 2
            property real implicitW: 0
            Repeater {
                model: mp.menuGroups
                delegate: Rectangle {
                    id: mg
                    required property var modelData
                    required property int index
                    readonly property bool first: index === 0
                    readonly property bool last: index === mp.menuGroups.length - 1
                    width: menuCol.width
                    height: mgCol.height + mp.px(8)
                    color: mp.m3High
                    topLeftRadius: mp.rc(first ? mp.px(16) : mp.px(6)); topRightRadius: mp.rc(first ? mp.px(16) : mp.px(6))
                    bottomLeftRadius: mp.rc(last ? mp.px(16) : mp.px(6)); bottomRightRadius: mp.rc(last ? mp.px(16) : mp.px(6))
                    Column {
                        id: mgCol
                        x: mp.px(4); y: mp.px(4)
                        width: parent.width - mp.px(8)
                        spacing: 2
                        Repeater {
                            model: mg.modelData
                            delegate: Item {
                                id: mi
                                required property var modelData
                                width: mgCol.width
                                height: mp.px(44)
                                opacity: mi.modelData.disabled ? 0.38 : 1
                                Component.onCompleted: menuCol.implicitW = Math.max(menuCol.implicitW, miTxt.implicitWidth + miKey.implicitWidth + mp.px(92))
                                Spring { mp: menuLayer.mp; id: miH; token: "effectsFast"; target: miMa.containsMouse && !mi.modelData.disabled ? 1 : 0 }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: mp.rc(mp.px(12))
                                    color: mi.modelData.danger ? mp.cError : mp.cOnSurface
                                    opacity: (mi.modelData.danger ? 0.12 : 0.08) * Math.max(0, miH.value)
                                }
                                Glyph {
                                    id: miIco
                                    x: mp.px(12)
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: mi.modelData.icon || ""
                                    size: mp.px(20)
                                    color: mi.modelData.danger ? mp.cError : mp.cOnSurfVar
                                }
                                T {
                                    id: miTxt
                                    mp: menuLayer.mp
                                    anchors.left: miIco.right; anchors.leftMargin: mp.px(12)
                                    anchors.right: miKey.left; anchors.rightMargin: mp.px(8)
                                    anchors.verticalCenter: parent.verticalCenter
                                    role: "labelLarge"
                                    text: mi.modelData.label || ""
                                    color: mi.modelData.danger ? mp.cError : mp.cOnSurface
                                }
                                T {
                                    id: miKey
                                    mp: menuLayer.mp
                                    anchors.right: parent.right; anchors.rightMargin: mp.px(12)
                                    anchors.verticalCenter: parent.verticalCenter
                                    role: "labelMedium"
                                    text: mi.modelData.key || ""
                                    color: mp.cOnSurfVar
                                }
                                MouseArea {
                                    id: miMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !mi.modelData.disabled
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mp.runMenu(mi.modelData)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
