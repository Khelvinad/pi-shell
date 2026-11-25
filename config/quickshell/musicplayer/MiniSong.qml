import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: ms
    property var mp: null
    property var tr: null
    signal play()
    signal menu(real x, real y)
    height: mp.px(64)
    readonly property bool isCur: !!tr && tr.p === mp.curPath
    Spring { mp: ms.mp; id: msHovS; token: "effectsFast"; target: msHov.hovered ? 1 : 0 }
    Spring { mp: ms.mp; id: msSel; token: "spatialFast"; eps: 0.002; target: ms.isCur ? 1 : 0 }
    Rectangle {
        anchors.fill: parent; anchors.margins: 1
        radius: mp.rc(mp.px(12) + mp.px(12) * Math.max(0, Math.min(1, msSel.value)))
        color: ms.isCur ? mp.m3SecCont : "transparent"
        Rectangle { anchors.fill: parent; radius: parent.radius; color: mp.cOnSurface; opacity: 0.08 * Math.max(0, msHovS.value) }
    }
    Cover {
        id: msArt
        mp: ms.mp
        x: mp.px(8)
        anchors.verticalCenter: parent.verticalCenter
        width: mp.px(48); height: width; r: mp.px(12)
        src: ms.tr ? (ms.tr.art || "") : ""
        Rectangle {
            anchors.fill: parent; radius: parent.r
            color: Qt.rgba(0, 0, 0, 0.5)
            visible: msHov.hovered || ms.isCur
            Glyph { anchors.centerIn: parent; text: ms.isCur && mp.playing ? "pause" : "play_arrow"; size: mp.px(26); color: "white" }
        }
    }
    Column {
        anchors.left: msArt.right; anchors.leftMargin: mp.px(14)
        anchors.right: msDur.left; anchors.rightMargin: mp.px(8)
        anchors.verticalCenter: parent.verticalCenter
        T { mp: ms.mp; width: parent.width; role: "bodyLarge"; emph: ms.isCur; text: ms.tr ? ms.tr.t : ""; color: ms.isCur ? mp.m3OnSecCont : mp.cOnSurface }
        T { mp: ms.mp; width: parent.width; role: "bodyMedium"; text: ms.tr ? mp.artistOf(ms.tr) + (ms.tr.al ? "  ·  " + ms.tr.al : "") : ""; color: mp.cOnSurfVar }
    }
    T {
        id: msDur
        mp: ms.mp
        anchors.right: parent.right; anchors.rightMargin: mp.px(16)
        anchors.verticalCenter: parent.verticalCenter
        role: "labelLarge"
        text: ms.tr ? mp.fmtTime(ms.tr.dur) : ""
        color: mp.cOnSurfVar
    }
    HoverHandler { id: msHov; cursorShape: Qt.PointingHandCursor }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (m) => {
            if (m.button === Qt.RightButton) { var g = mapToItem(mp.rootBg, m.x, m.y); ms.menu(g.x, g.y); }
            else if (ms.isCur) mp.togglePlay();
            else ms.play();
        }
    }
}
