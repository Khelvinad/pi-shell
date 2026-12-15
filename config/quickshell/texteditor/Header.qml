pragma ComponentBehavior: Bound
import QtQuick
import "../appkit"
import "../ui" as RcUi

Item {
    id: header
    required property var ed
    width: parent.width
    height: ed.px(52)

    Rectangle {
        id: appBadge
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        width: ed.px(34)
        height: width
        radius: ed.rc(ed.px(8))
        border.width: 1; border.color: ed.ga(ed.cMuted, ed.alloyLine * 0.55)
        color: ed.ga(ed.cPrimary, 0.18)
        Glyph { anchors.centerIn: parent; text: "edit_note"; size: ed.px(20); color: ed.cPrimary }
    }

    Row {
        id: headLeft
        anchors.left: appBadge.right
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        BarBtn {
            id: fileBtn
            glyph: "description"
            label: ed.tx("Archivo", "File")
            arrow: true
            active: ed.menuOpen && ed.menuSource === "file"
            onClicked: {
                if (ed.menuOpen) { ed.closeMenu(); ed.refocus(); return; }
                var g = fileBtn.mapToItem(ed.rootBg, 0, fileBtn.height + 6);
                ed.fileMenu(g.x, g.y);
            }
        }
        BarBtn {
            id: searchBtn
            glyph: "search"
            label: ed.tx("Buscar", "Search")
            active: ed.showSearch
            onClicked: { if (ed.showSearch) ed.closeSearch(); else ed.openSearch(); }
        }
    }

    Row {
        anchors.left: headLeft.right
        anchors.leftMargin: 18
        anchors.right: headRight.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        clip: true
        Glyph {
            visible: !!ed.cur
            anchors.verticalCenter: parent.verticalCenter
            text: ed.cur && ed.cur.untitled ? "edit_document" : "folder"
            size: ed.px(15)
            color: ed.cMuted
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - 30)
            text: !ed.cur ? "" : ed.cur.untitled ? ed.tx("Documento sin guardar", "Unsaved document") : ed.prettyPath(ed.cur.path)
            elide: Text.ElideMiddle; RcUi.Marquee {}
            font.family: ed.fontB
            font.pixelSize: ed.px(12)
            color: ed.cMuted
        }
    }

    Row {
        id: headRight
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        AppIconBtn {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "wrap_text"
            tip: ed.tx("Ajuste de línea (Alt+Z)", "Word wrap (Alt+Z)")
            active: ed.wrap
            onClicked: ed.wrap = !ed.wrap
        }
        AppIconBtn {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "folder_open"
            tip: ed.tx("Abrir en Archivos (Ctrl+O)", "Open from Files (Ctrl+O)")
            onClicked: ed.openViaExplorer("")
        }
        Item { width: 4; height: 1 }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 36
            height: 36
            radius: ed.rc(10)
            color: closeHov.hovered ? Qt.darker(ed.cError, 1.5) : "transparent"
            Behavior on color { ColorAnimation { duration: ed.themeSwitching ? 0 : 220; easing.type: Easing.OutCubic } }
            Glyph {
                anchors.centerIn: parent
                text: "close"
                size: 18
                color: closeHov.hovered ? ed.cError : ed.cOnSurfVar
                Behavior on color { ColorAnimation { duration: ed.themeSwitching ? 0 : 220 } }
            }
            HoverHandler { id: closeHov; cursorShape: Qt.PointingHandCursor }
            MouseArea { anchors.fill: parent; onClicked: ed.requestExit(false) }
        }
    }
}
