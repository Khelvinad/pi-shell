import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: fab
    property var mp: null
    property string glyph: "add"
    property string text: ""
    property bool extended: text !== ""
    property string tone: "primary"
    property string tip: ""
    signal clicked()
    readonly property var cols: tone === "secondary" ? [mp.m3SecCont, mp.m3OnSecCont]
                              : tone === "tertiary" ? [mp.m3TerCont, mp.m3OnTerCont]
                              : [mp.cPrimCont, mp.m3OnPrimCont]
    Spring { mp: fab.mp; id: fabR; token: "spatialFast"; eps: 0.002; target: fabMa.pressed ? 1 : 0 }
    Spring { mp: fab.mp; id: fabE; token: "spatialDefault"; eps: 0.002; target: fab.extended ? 1 : 0 }
    Spring { mp: fab.mp; id: fabS; token: "effectsFast"; target: fabMa.pressed ? 0.12 : (fabMa.containsMouse ? 0.08 : 0) }
    readonly property real ev: Math.max(0, fabE.value)
    readonly property real rad: mp.rc(mp.px(16) - mp.px(4) * fabR.value)
    implicitHeight: mp.px(56)
    implicitWidth: fabRow.implicitWidth + 2 * (mp.px(16) * (1 - Math.min(1, ev)) + mp.px(20) * ev)
    width: implicitWidth
    height: implicitHeight
    Rectangle { y: 3; width: parent.width; height: parent.height; radius: fab.rad; color: mp.ga("#000000", mp.light ? 0.18 : 0.45) }
    Rectangle { anchors.fill: parent; radius: fab.rad; color: fab.cols[0]; Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : 160 } } }
    Rectangle { anchors.fill: parent; radius: fab.rad; color: fab.cols[1]; opacity: Math.max(0, fabS.value) }
    Row {
        id: fabRow
        anchors.centerIn: parent
        spacing: mp.px(12) * fab.ev
        Glyph { text: fab.glyph; size: mp.px(24); color: fab.cols[1]; anchors.verticalCenter: parent.verticalCenter }
        Item {
            width: fabLbl.implicitWidth * fab.ev; height: fabLbl.implicitHeight; clip: true
            anchors.verticalCenter: parent.verticalCenter
            T { mp: fab.mp; id: fabLbl; text: fab.text; role: "titleMedium"; color: fab.cols[1]; opacity: fab.ev; elide: Text.ElideNone }
        }
    }
    MouseArea {
        id: fabMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: { if (containsMouse && fab.tip !== "" && !fab.extended) mp.showTip(fab.tip, fab); else mp.hideTip(fab); }
        onClicked: { mp.hideTip(fab); fab.clicked(); }
    }
}
