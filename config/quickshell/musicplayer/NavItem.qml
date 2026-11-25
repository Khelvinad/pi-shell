import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: nv
    property var mp: null
    property string glyph: ""
    property string label: ""
    property int count: 0
    property bool active: false
    property bool compact: false
    signal clicked()
    readonly property real e: mp.railE
    height: mp.px(66) - mp.px(10) * e
    Spring { mp: nv.mp; id: nvInd; token: "spatialFast"; eps: 0.002; target: nv.active ? 1 : 0 }
    Spring { mp: nv.mp; id: nvH; token: "effectsFast"; target: nvMa.containsMouse ? 1 : 0 }
    Item {
        anchors.fill: parent
        opacity: 1 - nv.e
        visible: opacity > 0.01
        Rectangle { x: (parent.width - mp.px(56)) / 2; y: mp.px(4); width: mp.px(56); height: mp.px(32); radius: mp.rc(mp.px(16)); color: mp.cOnSurface; opacity: 0.08 * nvH.value }
        Rectangle {
            width: mp.px(56) * Math.max(0, nvInd.value); height: mp.px(32); radius: mp.rc(mp.px(16))
            x: (parent.width - width) / 2; y: mp.px(4)
            color: mp.m3SecCont
            visible: nvInd.value > 0.01
        }
        Glyph { x: (parent.width - width) / 2; y: mp.px(8); width: mp.px(24); height: mp.px(24); text: nv.glyph; size: mp.px(24); color: nv.active ? mp.m3OnSecCont : mp.cOnSurfVar }
        T {
            mp: nv.mp
            anchors.horizontalCenter: parent.horizontalCenter
            y: mp.px(40)
            width: Math.min(implicitWidth, parent.width - mp.px(4))
            horizontalAlignment: Text.AlignHCenter
            role: "labelMedium"
            emph: nv.active
            text: nv.label
            color: nv.active ? mp.cOnSurface : mp.cOnSurfVar
        }
    }
    Item {
        anchors.fill: parent
        opacity: nv.e
        visible: opacity > 0.01
        Rectangle { y: (parent.height - mp.px(56)) / 2; width: parent.width; height: mp.px(56); radius: mp.rc(mp.px(28)); color: mp.cOnSurface; opacity: 0.08 * nvH.value }
        Rectangle {
            y: (parent.height - mp.px(56)) / 2
            width: parent.width * Math.max(0, nvInd.value); height: mp.px(56); radius: mp.rc(mp.px(28))
            color: mp.m3SecCont
            visible: nvInd.value > 0.01
        }
        Glyph { id: nvIco; x: mp.px(16); anchors.verticalCenter: parent.verticalCenter; text: nv.glyph; size: mp.px(24); color: nv.active ? mp.m3OnSecCont : mp.cOnSurfVar }
        T {
            mp: nv.mp
            anchors.left: nvIco.right; anchors.leftMargin: mp.px(12)
            anchors.right: nvCount.left; anchors.rightMargin: mp.px(6)
            anchors.verticalCenter: parent.verticalCenter
            role: "labelLarge"
            emph: nv.active
            text: nv.label
            color: nv.active ? mp.m3OnSecCont : mp.cOnSurfVar
        }
        T {
            id: nvCount
            mp: nv.mp
            anchors.right: parent.right; anchors.rightMargin: mp.px(16)
            anchors.verticalCenter: parent.verticalCenter
            role: "labelMedium"
            text: nv.count > 0 ? nv.count : ""
            color: nv.active ? mp.m3OnSecCont : mp.cOnSurfVar
        }
    }
    MouseArea { id: nvMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: nv.clicked() }
}
