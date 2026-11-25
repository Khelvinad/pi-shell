import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: tl
    property var mp: null
    property string label: ""
    property string sub: ""
    property string glyph: ""
    property string shape: "Cookie9Sided"
    property color tint: mp.cPrimary
    signal clicked()
    height: mp.px(84)
    Spring { mp: tl.mp; id: tlH; token: "spatialFast"; eps: 0.002; target: tlMa.containsMouse ? 1 : 0 }
    Spring { mp: tl.mp; id: tlP; token: "spatialFast"; eps: 0.0005; target: tlMa.pressed ? 1 : 0 }
    Spring { mp: tl.mp; id: tlRot; token: "spatialDefault"; eps: 0.01; target: tlMa.containsMouse ? 30 : 0 }
    scale: 1 - 0.025 * tlP.value
    Rectangle {
        anchors.fill: parent
        radius: mp.rc(mp.px(24) + mp.px(8) * Math.max(0, Math.min(1, tlH.value)))
        color: mp.mixc(mp.m3Low, tl.tint, 0.16 + 0.06 * Math.max(0, tlH.value))
    }
    ShapeView {
        id: tlIc
        mp: tl.mp
        visible: tl.glyph !== ""
        x: mp.px(16)
        anchors.verticalCenter: parent.verticalCenter
        width: mp.px(52); height: width
        from: tl.shape; to: "Circle"; t: 0.35 * Math.max(0, tlH.value); rot: tlRot.value
        inset: 0.96
        fill: mp.mixc(mp.m3Low, tl.tint, 0.45)
        Glyph { anchors.centerIn: parent; text: tl.glyph; size: mp.px(24); color: mp.light ? mp.mixc(tl.tint, "#000000", 0.5) : mp.mixc(tl.tint, "#ffffff", 0.6) }
    }
    Column {
        anchors.left: tlIc.visible ? tlIc.right : parent.left
        anchors.leftMargin: tlIc.visible ? mp.px(14) : mp.px(20)
        anchors.right: parent.right; anchors.rightMargin: mp.px(12)
        anchors.verticalCenter: parent.verticalCenter
        T { mp: tl.mp; width: parent.width; role: "titleMedium"; emph: true; text: tl.label }
        T { mp: tl.mp; visible: tl.sub !== ""; width: parent.width; role: "bodyMedium"; text: tl.sub; color: mp.cOnSurfVar }
    }
    MouseArea { id: tlMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tl.clicked() }
}
