pragma ComponentBehavior: Bound
import QtQuick
import "../appkit"
import "../ui" as RcUi

FocusScope {
    id: welcome
    required property var ed
    required property var body
    anchors.fill: body.docHost
    visible: ed.docs.length === 0
    Column {
        anchors.centerIn: parent
        spacing: 16
        width: Math.min(parent.width - 60, ed.px(420))
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: ed.px(64)
            height: width
            radius: ed.rc(width / 2)
            color: ed.ga(ed.cPrimary, 0.16)
            Glyph { anchors.centerIn: parent; text: "edit_note"; size: ed.px(34); color: ed.cPrimary }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ed.tx("Editor de texto", "Text editor")
            font.family: ed.fontA
            font.pixelSize: ed.px(20)
            font.weight: Font.DemiBold
            color: ed.cOnSurface
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            AppPillBtn { glyph: "note_add"; label: ed.tx("Nuevo archivo", "New file"); primary: true; onClicked: ed.newTab() }
            AppPillBtn { glyph: "folder_open"; label: ed.tx("Abrir…", "Open…"); onClicked: ed.openViaExplorer("") }
        }
        Text {
            visible: ed.recent.length > 0
            text: ed.tx("Recientes", "Recent")
            font.family: ed.fontB
            font.pixelSize: ed.px(11.5)
            font.weight: Font.DemiBold
            color: ed.cMuted
            topPadding: 6
        }
        Column {
            width: parent.width
            spacing: 2
            Repeater {
                model: ed.recent.slice(0, 8)
                delegate: Rectangle {
                    id: rr
                    required property var modelData
                    width: parent.width
                    height: ed.px(40)
                    radius: ed.rc(12)
                    color: rrHov.hovered ? ed.hovCol : "transparent"
                    Glyph { id: rrIco; x: 12; anchors.verticalCenter: parent.verticalCenter; text: ed.fileIcon(rr.modelData); size: ed.px(17); color: ed.cPrimary }
                    Column {
                        anchors.left: rrIco.right
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        Text { width: parent.width; text: ed.baseName(rr.modelData); elide: Text.ElideRight; RcUi.Marquee {} font.family: ed.fontB; font.pixelSize: ed.px(12.5); font.weight: Font.Medium; color: ed.cOnSurface }
                        Text { width: parent.width; text: ed.prettyPath(ed.dirName(rr.modelData)); elide: Text.ElideMiddle; RcUi.Marquee {} font.family: ed.fontB; font.pixelSize: ed.px(10.5); color: ed.cMuted }
                    }
                    HoverHandler { id: rrHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea { anchors.fill: parent; onClicked: ed.openPath(rr.modelData, {}) }
                }
            }
        }
    }
}
