import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: ac
    property var mp: null
    property string title: ""
    property string sub: ""
    property string art: ""
    property var arts: art ? [art] : []
    property string glyph: "album"
    property bool round: false
    property bool isNew: false
    property bool canPlay: true
    signal open()
    signal play()
    signal menu(real x, real y)
    Spring { mp: ac.mp; id: acH; token: "spatialFast"; eps: 0.002; target: acMa.containsMouse || acPlayMa.containsMouse ? 1 : 0 }
    Spring { mp: ac.mp; id: acP; token: "spatialFast"; eps: 0.0005; target: acMa.pressed ? 1 : 0 }
    Spring { mp: ac.mp; id: acRot; token: "spatialDefault"; eps: 0.01; target: acMa.containsMouse || acPlayMa.containsMouse ? 15 : 0 }
    Item {
        id: acArt
        x: mp.px(8); y: mp.px(8)
        width: parent.width - mp.px(16)
        height: width
        scale: 1 - 0.035 * acP.value
        Mosaic {
            mp: ac.mp
            anchors.fill: parent
            visible: !ac.isNew
            r: mp.px(24) + mp.px(12) * Math.max(0, Math.min(1, acH.value))
            shape: ac.round ? "Cookie12Sided" : ""
            shapeRot: acRot.value
            arts: ac.arts
            glyph: ac.glyph
        }
        Rectangle {
            anchors.fill: parent
            visible: ac.isNew
            radius: mp.rc(mp.px(24) + mp.px(12) * Math.max(0, Math.min(1, acH.value)))
            color: mp.mixc(mp.m3Low, mp.cPrimary, 0.06 + 0.06 * acH.value)
            border.width: 1
            border.color: mp.m3OutlineVar
            ShapeView {
                mp: ac.mp
                anchors.centerIn: parent
                width: parent.width * 0.42; height: width
                from: "Cookie9Sided"; to: "Sunny"; t: Math.max(0, acH.value); rot: acRot.value * 2
                fill: mp.m3TerCont
                Glyph { anchors.centerIn: parent; text: "add"; size: parent.width * 0.5; color: mp.m3OnTerCont }
            }
        }
        Item {
            id: acPlay
            visible: !ac.isNew && ac.canPlay
            anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.margins: ac.round ? parent.width * 0.06 : mp.px(12)
            width: mp.px(52); height: width
            Spring { mp: ac.mp; id: acPlayIn; token: "spatialFast"; eps: 0.002; target: acMa.containsMouse || acPlayMa.containsMouse ? 1 : 0 }
            Spring { mp: ac.mp; id: acPlayR; token: "spatialFast"; eps: 0.002; target: acPlayMa.pressed ? 1 : (acPlayMa.containsMouse ? 0.6 : 0) }
            opacity: Math.max(0, Math.min(1, acPlayIn.value))
            scale: 0.6 + 0.4 * acPlayIn.value
            transformOrigin: Item.BottomRight
            Rectangle {
                anchors.fill: parent
                radius: mp.rc(width / 2 - (width / 2 - mp.px(14)) * Math.max(0, Math.min(1.2, acPlayR.value)))
                color: mp.cPrimary
                Glyph { anchors.centerIn: parent; text: "play_arrow"; size: mp.px(28); color: mp.cOnPrimary }
            }
            MouseArea { id: acPlayMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ac.play() }
        }
    }
    Column {
        anchors.top: acArt.bottom; anchors.topMargin: mp.px(10)
        x: mp.px(10)
        width: parent.width - mp.px(20)
        T {
            mp: ac.mp
            width: parent.width
            horizontalAlignment: ac.round ? Text.AlignHCenter : Text.AlignLeft
            role: "titleMedium"
            emph: true
            text: ac.title
            color: ac.isNew ? mp.cPrimary : mp.cOnSurface
        }
        T {
            mp: ac.mp
            width: parent.width
            horizontalAlignment: ac.round ? Text.AlignHCenter : Text.AlignLeft
            role: "bodyMedium"
            text: ac.sub
            color: mp.cOnSurfVar
        }
    }
    MouseArea {
        id: acMa
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (m) => {
            if (m.button === Qt.RightButton) { var g = mapToItem(mp.rootBg, m.x, m.y); ac.menu(g.x, g.y); }
            else ac.open();
        }
        onDoubleClicked: (m) => { if (m.button === Qt.LeftButton && !ac.isNew && ac.canPlay) ac.play(); }
    }
}
