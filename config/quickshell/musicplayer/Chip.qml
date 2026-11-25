import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: chp
    property var mp: null
    property string label: ""
    property bool active: false
    signal clicked()
    implicitHeight: mp.px(32)
    implicitWidth: chpRow.implicitWidth + mp.px(32)
    width: implicitWidth
    height: implicitHeight
    Spring { mp: chp.mp; id: chpSel; token: "spatialFast"; eps: 0.002; target: chp.active ? 1 : 0 }
    Spring { mp: chp.mp; id: chpS; token: "effectsFast"; target: chpMa.pressed ? 0.12 : (chpMa.containsMouse ? 0.08 : 0) }
    readonly property real f: Math.max(0, Math.min(1, chpSel.value))
    Rectangle {
        anchors.fill: parent
        radius: mp.rc(mp.px(8) + mp.px(8) * chp.f)
        color: chp.active ? mp.m3SecCont : "transparent"
        border.width: chp.active ? 0 : 1
        border.color: mp.m3OutlineVar
        Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : 140 } }
    }
    Rectangle { anchors.fill: parent; radius: mp.rc(mp.px(8) + mp.px(8) * chp.f); color: mp.cOnSurface; opacity: Math.max(0, chpS.value) }
    Row {
        id: chpRow
        anchors.centerIn: parent
        spacing: mp.px(8) * chp.f
        Item {
            width: mp.px(18) * chp.f; height: mp.px(18); clip: true
            anchors.verticalCenter: parent.verticalCenter
            Glyph { text: "check"; size: mp.px(18); color: mp.m3OnSecCont }
        }
        T {
            mp: chp.mp
            anchors.verticalCenter: parent.verticalCenter
            role: "labelLarge"
            text: chp.label
            elide: Text.ElideNone
            color: chp.active ? mp.m3OnSecCont : mp.cOnSurfVar
        }
    }
    MouseArea { id: chpMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chp.clicked() }
}
