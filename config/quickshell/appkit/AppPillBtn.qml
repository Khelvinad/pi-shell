import QtQuick
import QtQuick.Window

Rectangle {
    id: pb
    readonly property var win: Window.window
    property string glyph: ""
    property string label: ""
    property bool primary: false
    property bool danger: false
    signal clicked()
    implicitHeight: win.px(32)
    implicitWidth: pbRow.width + win.px(28)
    width: implicitWidth
    height: implicitHeight
    radius: win.rc(Math.min(win.px(8), height / 2))
    border.width: primary ? 0 : 1
    border.color: win.ga(base, win.alloyLine * 0.75)
    opacity: enabled ? 1 : 0.4
    readonly property color base: danger ? win.cError : win.cPrimary
    color: primary ? (pbHov.hovered ? Qt.lighter(base, 1.08) : base)
                   : (pbHov.hovered ? win.ga(base, 0.22) : win.ga(base, 0.12))
    Behavior on color { ColorAnimation { duration: win.themeSwitching ? 0 : 160 } }
    Row {
        id: pbRow
        anchors.centerIn: parent
        spacing: 6
        Glyph {
            visible: pb.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: pb.glyph
            size: win.px(16)
            color: pb.primary ? (pb.danger ? Qt.darker(win.cError, 3) : win.cOnPrimary) : pb.base
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: pb.label
            font.family: win.fontB
            font.pixelSize: win.px(12.5)
            font.weight: Font.DemiBold
            color: pb.primary ? (pb.danger ? Qt.darker(win.cError, 3) : win.cOnPrimary) : pb.base
        }
    }
    HoverHandler { id: pbHov; cursorShape: Qt.PointingHandCursor }
    MouseArea { anchors.fill: parent; onClicked: pb.clicked() }
}
