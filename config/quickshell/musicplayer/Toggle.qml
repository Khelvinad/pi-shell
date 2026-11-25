import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: tg
    property var mp: null
    property bool checked: false
    property bool icons: true
    signal toggled()
    implicitWidth: mp.px(52)
    implicitHeight: mp.px(32)
    width: implicitWidth
    height: implicitHeight
    Spring { mp: tg.mp; id: tgPos; token: "spatialFast"; eps: 0.002; target: tg.checked ? 1 : 0 }
    Spring { mp: tg.mp; id: tgH; token: "spatialFast"; eps: 0.05; target: tgMa.pressed ? 28 : ((tg.checked || tg.icons) ? 24 : 16) }
    Rectangle {
        anchors.fill: parent
        radius: mp.rc(height / 2)
        color: tg.checked ? mp.cPrimary : mp.m3Highest
        border.width: 2
        border.color: tg.checked ? mp.cPrimary : mp.m3Outline
        Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : 140 } }
    }
    Rectangle {
        readonly property real d: mp.px(tgH.value)
        width: d; height: d; radius: mp.rc(d / 2)
        x: mp.px(16) + tgPos.value * mp.px(20) - d / 2
        y: (tg.height - d) / 2
        color: tg.checked ? mp.cOnPrimary : (tgMa.pressed ? mp.cOnSurfVar : mp.m3Outline)
        Glyph {
            anchors.centerIn: parent
            visible: tg.icons
            text: tg.checked ? "check" : "close"
            size: mp.px(16)
            color: tg.checked ? mp.cPrimary : mp.m3Highest
        }
    }
    MouseArea { id: tgMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tg.toggled() }
}
