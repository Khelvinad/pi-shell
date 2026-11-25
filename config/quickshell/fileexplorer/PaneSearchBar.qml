import QtQuick
import QtQuick.Layouts
import "../appkit"

Rectangle {
    required property var fm
    required property var pane
    Layout.fillWidth: true
    visible: pane.isTrash
    Layout.preferredHeight: fm.px(46)
    radius: fm.rc(18)
    color: fm.bgCont
    Row {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        Glyph { anchors.verticalCenter: parent.verticalCenter; text: "delete"; size: fm.px(20); color: fm.cPrimary }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: fm.tx("Papelera", "Trash") + "  ·  " + fm.countLabel(pane.raw.length)
            font.family: fm.fontA
            font.pixelSize: fm.px(13)
            font.weight: Font.DemiBold
            color: fm.cOnSurface
        }
    }
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        AppPillBtn {
            glyph: "restore_from_trash"
            label: pane.selCount ? fm.tx("Restaurar selección", "Restore selection") : fm.tx("Restaurar todo", "Restore all")
            enabled: pane.raw.length > 0
            onClicked: fm.restoreTrash(pane.selCount ? pane.targets() : pane.raw)
        }
        AppPillBtn {
            glyph: "delete_forever"
            label: fm.tx("Vaciar papelera", "Empty trash")
            danger: true
            primary: true
            enabled: pane.raw.length > 0
            onClicked: fm.purgeTrash(null)
        }
    }
}
