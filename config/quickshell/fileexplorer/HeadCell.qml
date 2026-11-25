import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: hc
    readonly property var fm: Window.window
    property string label: ""
    property string key: ""
    property int align: Text.AlignLeft
    height: parent ? parent.height : 28
    clip: true
    readonly property bool on: key !== "" && fm.sortKey === key
    Row {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: hc.align === Text.AlignLeft ? parent.left : undefined
        anchors.right: hc.align === Text.AlignRight ? parent.right : undefined
        anchors.leftMargin: 8
        anchors.rightMargin: 10
        spacing: 2
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: hc.label
            font.family: fm.fontB
            font.pixelSize: fm.px(11)
            font.weight: hc.on ? Font.Bold : Font.DemiBold
            color: hc.on ? fm.cPrimary : fm.cMuted
        }
        Glyph {
            visible: hc.on
            anchors.verticalCenter: parent.verticalCenter
            text: fm.sortAsc ? "arrow_upward" : "arrow_downward"
            size: fm.px(13)
            color: fm.cPrimary
        }
    }
    HoverHandler { id: hcHov; enabled: hc.key !== ""; cursorShape: Qt.PointingHandCursor }
    MouseArea {
        anchors.fill: parent
        enabled: hc.key !== ""
        onClicked: { if (fm.sortKey === hc.key) fm.sortAsc = !fm.sortAsc; else { fm.sortKey = hc.key; fm.sortAsc = hc.key === "name" || hc.key === "type"; } }
    }
}
