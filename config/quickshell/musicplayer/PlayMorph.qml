import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: pm
    property var mp: null
    property real h: mp.px(56)
    signal clicked()
    Spring { mp: pm.mp; id: pmW; token: "spatialFast"; eps: 0.002; target: mp.playing ? 1 : 0 }
    Spring { mp: pm.mp; id: pmP; token: "spatialFast"; eps: 0.002; target: pmMa.pressed ? 1 : 0 }
    Spring { mp: pm.mp; id: pmS; token: "effectsFast"; target: pmMa.pressed ? 0.12 : (pmMa.containsMouse ? 0.08 : 0) }
    implicitWidth: pm.h * (1 + 0.35 * pmW.value)
    implicitHeight: pm.h
    width: implicitWidth
    height: implicitHeight
    readonly property real rad: {
        var base = pm.h / 2 + (pm.h * 0.32 - pm.h / 2) * pmW.value;
        return mp.rc(Math.max(0, Math.min(pm.h / 2, base + (pm.h * 0.2 - base) * pmP.value)));
    }
    Rectangle { anchors.fill: parent; radius: pm.rad; color: mp.cPrimary }
    Rectangle { anchors.fill: parent; radius: pm.rad; color: mp.cOnPrimary; opacity: Math.max(0, pmS.value) }
    Glyph {
        anchors.centerIn: parent
        text: mp.playing ? "pause" : "play_arrow"
        size: pm.h * 0.5
        color: mp.cOnPrimary
    }
    MouseArea { id: pmMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pm.clicked() }
}
