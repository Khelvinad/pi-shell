pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import "../appkit"

Rectangle {
    id: bb
    readonly property var ed: Window.window
    property string glyph: ""
    property string label: ""
    property bool arrow: false
    property bool active: false
    signal clicked()
    implicitHeight: ed.px(34)
    implicitWidth: bbRow.width + ed.px(26)
    width: implicitWidth
    height: implicitHeight
    radius: ed.rc(height / 2)
    color: active ? ed.ga(ed.cPrimary, 0.20) : (bbHov.hovered ? ed.hovCol : ed.ga(ed.cOnSurfVar, 0.06))
    Behavior on color { ColorAnimation { duration: ed.themeSwitching ? 0 : 160; easing.type: Easing.OutCubic } }
    Row {
        id: bbRow
        anchors.centerIn: parent
        spacing: 6
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: bb.glyph
            size: ed.px(17)
            color: bb.active ? ed.cPrimary : ed.cOnSurfVar
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: bb.label
            font.family: ed.fontB
            font.pixelSize: ed.px(12.5)
            font.weight: Font.DemiBold
            color: bb.active ? ed.cPrimary : ed.cOnSurface
        }
        Glyph {
            visible: bb.arrow
            anchors.verticalCenter: parent.verticalCenter
            text: "expand_more"
            size: ed.px(16)
            color: bb.active ? ed.cPrimary : ed.cMuted
            rotation: bb.active ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        }
    }
    HoverHandler { id: bbHov; cursorShape: Qt.PointingHandCursor }
    MouseArea { anchors.fill: parent; onClicked: bb.clicked() }
}
