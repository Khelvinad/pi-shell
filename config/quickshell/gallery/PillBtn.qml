import QtQuick
import QtQuick.Window
import "../appkit"

Rectangle {
    id: pb
    readonly property var gal: Window.window
    property string glyph: ""
    property string label: ""
    property bool primary: false
    property bool danger: false
    signal clicked()
    implicitHeight: gal.px(36)
    implicitWidth: pbRow.width + gal.px(30)
    width: implicitWidth
    height: implicitHeight
    radius: gal.rc(height / 2)
    opacity: enabled ? 1 : 0.4
    readonly property color base: danger ? gal.cError : gal.cPrimary
    color: primary ? (pbHov.hovered ? Qt.lighter(base, 1.08) : base)
                   : (pbHov.hovered ? gal.ga(base, 0.22) : gal.ga(base, 0.12))
    Behavior on color { ColorAnimation { duration: gal.themeSwitching ? 0 : 160 } }
    Row {
        id: pbRow
        anchors.centerIn: parent
        spacing: 6
        Glyph {
            visible: pb.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: pb.glyph
            size: gal.px(18)
            color: pb.primary ? (pb.danger ? Qt.darker(gal.cError, 3) : gal.cOnPrimary) : pb.base
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: pb.label
            font.family: gal.fontB
            font.pixelSize: gal.px(13)
            font.weight: Font.DemiBold
            color: pb.primary ? (pb.danger ? Qt.darker(gal.cError, 3) : gal.cOnPrimary) : pb.base
        }
    }
    HoverHandler { id: pbHov; cursorShape: Qt.PointingHandCursor }
    MouseArea { anchors.fill: parent; onClicked: pb.clicked() }
}
