pragma ComponentBehavior: Bound
import QtQuick
import "../appkit"
import "../ui" as RcUi

Rectangle {
    id: banner
    required property var ed
    required property var doc
    readonly property bool show: doc.changedOnDisk || doc.missing || (!doc.writable && !doc.untitled)
    visible: show
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    height: show ? ed.px(40) : 0
    color: ed.ga(doc.writable ? ed.cTertiary : ed.cError, 0.12)
    Glyph {
        id: bnIco
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        text: doc.missing ? "delete" : doc.changedOnDisk ? "sync_problem" : "lock"
        size: ed.px(17)
        color: doc.writable ? ed.cTertiary : ed.cError
    }
    Text {
        anchors.left: bnIco.right
        anchors.leftMargin: 10
        anchors.right: bnBtns.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight; RcUi.Marquee {}
        text: doc.missing ? ed.tx("El archivo se eliminó o se movió. Guarda para volver a crearlo.", "The file was deleted or moved. Save to recreate it.")
            : doc.changedOnDisk ? ed.tx("El archivo cambió en el disco y tienes cambios sin guardar.", "The file changed on disk and you have unsaved changes.")
            : ed.tx("Solo lectura: no tienes permiso para guardar aquí.", "Read-only: you can't save here.")
        font.family: ed.fontB
        font.pixelSize: ed.px(12)
        color: ed.cOnSurface
    }
    Row {
        id: bnBtns
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        AppPillBtn {
            visible: doc.changedOnDisk
            height: ed.px(28)
            label: ed.tx("Recargar", "Reload")
            onClicked: ed.reloadDoc(doc)
        }
        AppPillBtn {
            visible: doc.changedOnDisk
            height: ed.px(28)
            label: ed.tx("Mantener los míos", "Keep mine")
            onClicked: doc.changedOnDisk = false
        }
        AppPillBtn {
            visible: !doc.writable && !doc.changedOnDisk && !doc.missing
            height: ed.px(28)
            label: ed.tx("Guardar como…", "Save as…")
            onClicked: ed.openSaveAs(doc, null)
        }
    }
}
