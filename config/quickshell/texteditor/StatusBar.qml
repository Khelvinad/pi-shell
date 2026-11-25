pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: statusBar
    required property var ed
    anchors.bottom: parent.bottom
    width: parent.width
    height: ed.px(32)
    readonly property var d: ed.cur
    Row {
        x: ed.px(18)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 16
        visible: !!statusBar.d
        StatusText {
            text: !statusBar.d ? "" : ed.tx("Lín ", "Ln ") + (statusBar.d.curLine + 1) + ", " + ed.tx("Col ", "Col ") + (statusBar.d.curCol + 1)
            onClicked: ed.askGoto()
        }
        StatusText {
            visible: !!statusBar.d && statusBar.d.selChars > 0
            text: !statusBar.d ? "" : ed.fmtNum(statusBar.d.selChars) + ed.tx(" seleccionados", " selected")
                  + (statusBar.d.selHi > statusBar.d.selLo ? " (" + (statusBar.d.selHi - statusBar.d.selLo + 1) + ed.tx(" líneas)", " lines)") : "")
            color: ed.cPrimary
        }
        StatusText {
            visible: !!statusBar.d && (statusBar.d.changedOnDisk || statusBar.d.missing || !statusBar.d.writable)
            text: !statusBar.d ? "" : statusBar.d.missing ? ed.tx("Eliminado del disco", "Deleted from disk")
                : statusBar.d.changedOnDisk ? ed.tx("Cambiado en el disco", "Changed on disk")
                : ed.tx("Solo lectura", "Read-only")
            color: ed.cError
        }
    }
    Row {
        anchors.right: parent.right
        anchors.rightMargin: ed.px(18)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 16
        visible: !!statusBar.d
        StatusText { text: !statusBar.d ? "" : ed.fmtNum(statusBar.d.lineTotal) + (statusBar.d.lineTotal === 1 ? ed.tx(" línea", " line") : ed.tx(" líneas", " lines")) }
        StatusText {
            text: !statusBar.d ? "" : statusBar.d.useTabs ? ed.tx("Tabulaciones", "Tabs") : ed.tx("Espacios: ", "Spaces: ") + ed.tabSize
            tip: ed.tx("Clic: alternar tabulaciones / espacios", "Click: toggle tabs / spaces")
            onClicked: statusBar.d.useTabs = !statusBar.d.useTabs
        }
        StatusText {
            text: !statusBar.d ? "" : statusBar.d.eol === "\r\n" ? "CRLF" : statusBar.d.eol === "\r" ? "CR" : "LF"
            tip: ed.tx("Fin de línea (clic para cambiar)", "Line ending (click to change)")
            onClicked: { var d = statusBar.d; d.eol = d.eol === "\n" ? "\r\n" : "\n"; d.metaDirty = true; d.recheck(); }
        }
        StatusText { text: !statusBar.d ? "" : statusBar.d.encoding.toUpperCase() + (statusBar.d.bom ? " BOM" : "") }
        StatusText {
            text: Math.round(ed.zoom * 100) + " %"
            tip: ed.tx("Zoom (Ctrl+rueda) · clic = 100 %", "Zoom (Ctrl+wheel) · click = 100 %")
            onClicked: ed.zoom = 1
        }
    }
}
