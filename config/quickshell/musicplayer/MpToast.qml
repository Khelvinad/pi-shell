import QtQuick
import "../appkit"

Rectangle {
    id: toastBox
    required property var mp
    z: 160
    property string keep: ""
    Connections { target: mp; function onToastTextChanged() { if (mp.toastText !== "") toastBox.keep = mp.toastText; } }
    Spring { mp: toastBox.mp; id: tsp; token: "spatialFast"; eps: 0.002; target: mp.toastText !== "" ? 1 : 0 }
    visible: tsp.value > 0.01
    anchors.horizontalCenter: parent.horizontalCenter
    y: toastBox.parent.height - (mp.barH + mp.px(20) + height) * Math.max(0, tsp.value) + (1 - Math.min(1, tsp.value)) * mp.px(20)
    opacity: Math.min(1, Math.max(0, tsp.value))
    width: Math.min(toastBox.parent.width - 80, Math.max(mp.px(300), toastRow.implicitWidth + mp.px(40)))
    height: Math.max(mp.px(52), toastRow.height + mp.px(24))
    radius: mp.rc(mp.px(16))
    color: mp.m3InvSurf
    Row {
        id: toastRow
        x: mp.px(20)
        anchors.verticalCenter: parent.verticalCenter
        spacing: mp.px(12)
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: mp.toastErr ? "error" : "check_circle"
            size: mp.px(20)
            color: mp.toastErr ? (mp.light ? mp.mixc(mp.cError, "#ffffff", 0.3) : mp.mixc(mp.cError, "#000000", 0.35)) : mp.m3InvOnSurf
        }
        T {
            mp: toastBox.mp
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, Math.min(mp.px(560), toastBox.parent.width - 160))
            role: "bodyMedium"
            text: toastBox.keep
            wrapMode: Text.Wrap
            maximumLineCount: 6
            color: mp.m3InvOnSurf
        }
    }
    MouseArea { anchors.fill: parent; onClicked: mp.toastText = "" }
}
