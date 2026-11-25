pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window

Text {
    id: stt
    readonly property var ed: Window.window
    property string tip: ""
    signal clicked()
    font.family: ed.fontB
    font.pixelSize: ed.px(11.5)
    color: sttHov.hovered ? ed.cOnSurface : ed.cMuted
    HoverHandler {
        id: sttHov
        cursorShape: Qt.PointingHandCursor
        onHoveredChanged: { if (hovered && stt.tip !== "") ed.showTip(stt.tip, stt); else ed.hideTip(stt); }
    }
    MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: stt.clicked() }
}
