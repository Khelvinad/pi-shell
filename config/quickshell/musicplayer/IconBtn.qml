import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: ib
    property var mp: null
    property string glyph: ""
    property string tip: ""
    property bool active: false
    property bool danger: false
    property string variant: "standard"
    property real gsize: mp.px(24)
    property real radius: mp.rc(Math.min(width, height) / 2)
    readonly property var cols: {
        if (variant === "filled") return [mp.cPrimary, mp.cOnPrimary, null];
        if (variant === "tonal" || active) return [mp.m3SecCont, mp.m3OnSecCont, null];
        if (variant === "outlined") return ["transparent", mp.cOnSurfVar, mp.m3OutlineVar];
        return ["transparent", (danger && ibMa.containsMouse) ? mp.cError : mp.cOnSurfVar, null];
    }
    property color glyphColor: cols[1]
    signal clicked()
    implicitWidth: mp.px(40)
    implicitHeight: mp.px(40)
    width: implicitWidth
    height: implicitHeight
    opacity: enabled ? 1 : 0.38
    Spring { mp: ib.mp; id: ibP; token: "spatialFast"; eps: 0.002; target: ibMa.pressed ? 1 : 0 }
    Spring { mp: ib.mp; id: ibA; token: "spatialFast"; eps: 0.002; target: ib.active ? 1 : 0 }
    Spring { mp: ib.mp; id: ibS; token: "effectsFast"; target: ibMa.pressed ? 0.12 : (ibMa.containsMouse ? 0.08 : 0) }
    readonly property real sqR: mp.rc(height >= mp.px(52) ? mp.px(16) : mp.px(12))
    readonly property real prR: mp.rc(height >= mp.px(52) ? mp.px(12) : mp.px(8))
    readonly property real baseR: radius + (sqR - radius) * Math.max(0, Math.min(1, ibA.value))
    readonly property real rad: Math.max(0, Math.min(Math.min(width, height) / 2, baseR + (prR - baseR) * ibP.value))
    Rectangle {
        anchors.fill: parent
        radius: ib.rad
        color: ib.cols[0]
        border.width: ib.cols[2] ? 1 : 0
        border.color: ib.cols[2] ? ib.cols[2] : "transparent"
        Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : 160 } }
    }
    Rectangle {
        anchors.fill: parent
        radius: ib.rad
        color: ib.danger && ib.variant === "standard" ? mp.cError : ib.glyphColor
        opacity: Math.max(0, ibS.value)
    }
    Glyph {
        anchors.centerIn: parent
        text: ib.glyph
        size: ib.gsize
        color: ib.glyphColor
        Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : 160 } }
    }
    MouseArea {
        id: ibMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: { if (containsMouse && ib.tip !== "") mp.showTip(ib.tip, ib); else mp.hideTip(ib); }
        onClicked: { mp.hideTip(ib); ib.clicked(); }
    }
}
