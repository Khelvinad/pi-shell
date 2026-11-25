import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: pb
    property var mp: null
    property string glyph: ""
    property string label: ""
    property bool primary: false
    property bool danger: false
    property bool square: false
    property string variant: primary ? "filled" : "tonal"
    signal clicked()
    implicitHeight: mp.px(40)
    readonly property real h: height
    readonly property real padX: h >= mp.px(90) ? mp.px(48) : h >= mp.px(52) ? mp.px(24) : h >= mp.px(38) ? mp.px(16) : mp.px(12)
    readonly property real gS: h >= mp.px(90) ? mp.px(32) : h >= mp.px(52) ? mp.px(24) : mp.px(20)
    readonly property real fS: h >= mp.px(90) ? mp.px(24) : h >= mp.px(52) ? mp.px(16) : mp.px(14)
    implicitWidth: pbRow.implicitWidth + padX * 2
    width: implicitWidth
    height: implicitHeight
    opacity: enabled ? 1 : 0.38
    readonly property real restR: mp.rc(square ? (h >= mp.px(52) ? mp.px(16) : mp.px(12)) : h / 2)
    readonly property real pressR: mp.rc(h >= mp.px(52) ? mp.px(12) : mp.px(8))
    Spring { mp: pb.mp; id: pbP; token: "spatialFast"; eps: 0.002; target: pbMa.pressed ? 1 : 0 }
    Spring { mp: pb.mp; id: pbS; token: "effectsFast"; target: pbMa.pressed ? 0.12 : (pbMa.containsMouse ? 0.08 : 0) }
    readonly property real rad: Math.max(0, Math.min(h / 2, restR + (pressR - restR) * pbP.value))
    readonly property var cols: {
        switch (variant) {
        case "filled": return danger ? [mp.cError, mp.m3OnError, null] : [mp.cPrimary, mp.cOnPrimary, null];
        case "outlined": return ["transparent", danger ? mp.cError : mp.cOnSurfVar, mp.m3OutlineVar];
        case "text": return ["transparent", danger ? mp.cError : mp.cPrimary, null];
        case "elevated": return [mp.m3Low, danger ? mp.cError : mp.cPrimary, null];
        default: return danger ? [mp.m3ErrCont, mp.m3OnErrCont, null] : [mp.m3SecCont, mp.m3OnSecCont, null];
        }
    }
    Rectangle {
        visible: pb.variant === "elevated"
        y: 1.5; width: parent.width; height: parent.height; radius: pb.rad
        color: mp.ga("#000000", mp.light ? 0.2 : 0.5)
    }
    Rectangle {
        anchors.fill: parent
        radius: pb.rad
        color: pb.cols[0]
        border.width: pb.cols[2] ? 1 : 0
        border.color: pb.cols[2] ? pb.cols[2] : "transparent"
        Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : 160 } }
    }
    Rectangle { anchors.fill: parent; radius: pb.rad; color: pb.cols[1]; opacity: Math.max(0, pbS.value) }
    Row {
        id: pbRow
        anchors.centerIn: parent
        spacing: pb.h >= mp.px(90) ? mp.px(12) : mp.px(8)
        Glyph {
            visible: pb.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: pb.glyph
            size: pb.gS
            color: pb.cols[1]
        }
        T {
            mp: pb.mp
            visible: pb.label !== ""
            anchors.verticalCenter: parent.verticalCenter
            role: "labelLarge"
            text: pb.label
            font.pixelSize: pb.fS
            lineHeight: pb.fS * 1.3
            elide: Text.ElideNone
            color: pb.cols[1]
        }
    }
    MouseArea { id: pbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pb.clicked() }
}
