import QtQuick
import "../appkit"
import "../ui" as RcUi

Item {
    id: header
    required property var fm
    x: 0
    y: 0
    width: parent.width
    height: fm.topH

    // App identity over the sidebar column, like Music / Settings
    Row {
        id: appBadge
        x: fm.px(20)
        width: Math.max(0, fm.sideW - x - fm.px(8))
        anchors.verticalCenter: parent.verticalCenter
        spacing: fm.px(12)
        clip: true
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: fm.px(40)
            height: width
            radius: fm.rc(fm.px(8))
            border.width: 1; border.color: fm.ga(fm.cMuted, fm.alloyLine * 0.55)
            color: fm.cPrimCont
            Glyph { anchors.centerIn: parent; text: "folder_open"; size: fm.px(22); color: fm.m3OnPrimCont }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, appBadge.width - fm.px(52))
            text: fm.picking ? fm.pickTitle : fm.tx("Archivos", "Files")
            elide: Text.ElideRight
            font.family: fm.fontA
            font.pixelSize: fm.px(22)
            font.weight: Font.DemiBold
            color: fm.cOnSurface
        }
    }

    ListView {
        RcUi.RoundClip { target: tabStrip }
        id: tabStrip
        x: fm.sideW + fm.px(4)
        width: Math.max(0, headRight.x - fm.px(12) - x)
        anchors.verticalCenter: parent.verticalCenter
        height: fm.px(40)
        orientation: ListView.Horizontal
        spacing: 4
        interactive: false
        clip: true
        model: fm.tabsModel
        readonly property real tabW: Math.max(fm.px(108), Math.min(fm.px(220), (width - fm.px(44) - spacing * count) / Math.max(1, count)))
        delegate: Rectangle {
            id: td
            required property int index
            required property string title
            required property string icon
            readonly property bool cur: index === fm.curTab
            width: tabStrip.tabW
            height: tabStrip.height
            radius: fm.rc(fm.px(8))
            border.width: td.cur ? 1 : 0; border.color: fm.ga(fm.cMuted, fm.alloyLine * 0.65)
            color: tdDrop.containsDrag ? fm.selStrong
                 : td.cur ? fm.cSecCont
                 : (tdHov.hovered ? fm.ga(fm.cOnSurface, 0.08) : "transparent")
            Behavior on color { ColorAnimation { duration: fm.themeSwitching ? 0 : 180; easing.type: Easing.OutCubic } }
            Glyph {
                id: tdIco
                x: fm.px(14)
                anchors.verticalCenter: parent.verticalCenter
                text: td.icon
                size: fm.px(18)
                color: td.cur ? fm.m3OnSecCont : fm.cOnSurfVar
            }
            Text {
                anchors.left: tdIco.right
                anchors.leftMargin: 8
                anchors.right: tdClose.left
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                text: td.title
                elide: Text.ElideRight; RcUi.Marquee {}
                font.family: fm.fontB
                font.pixelSize: fm.px(13.5)
                font.weight: td.cur ? Font.DemiBold : Font.Medium
                color: td.cur ? fm.m3OnSecCont : fm.cOnSurfVar
            }
            HoverHandler { id: tdHov }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                onClicked: (m) => {
                    if (m.button === Qt.MiddleButton) fm.closeTab(td.index);
                    else { fm.curTab = td.index; Qt.callLater(fm.refocus); }
                }
            }
            AppIconBtn {
                id: tdClose
                anchors.right: parent.right
                anchors.rightMargin: 5
                anchors.verticalCenter: parent.verticalCenter
                width: fm.px(24)
                height: fm.px(24)
                gsize: fm.px(14)
                glyph: "close"
                opacity: fm.tabsModel.count > 1 && (td.cur || tdHov.hovered) ? 1 : 0
                enabled: fm.tabsModel.count > 1
                onClicked: fm.closeTab(td.index)
            }
            DropArea {
                id: tdDrop
                anchors.fill: parent
                onEntered: (d) => { if (!d.hasUrls) { d.accepted = false; return; } tdSwitch.restart(); }
                onExited: tdSwitch.stop()
                onDropped: (d) => {
                    tdSwitch.stop();
                    var pg = tabRep.itemAt(td.index);
                    if (pg) fm.handleDrop(d, pg.activePane.isTrash ? "trash://" : pg.activePane.path, tdDrop);
                }
            }
            Timer { id: tdSwitch; interval: 650; onTriggered: fm.curTab = td.index }
        }
        footer: Item {
            width: fm.px(44)
            height: tabStrip.height
            AppIconBtn {
                anchors.centerIn: parent
                glyph: "add"
                tip: fm.tx("Nueva pestaña (Ctrl+T)", "New tab (Ctrl+T)")
                onClicked: fm.openTab(fm.activePane && !fm.activePane.isTrash ? fm.activePane.path : "")
            }
        }
    }

    Row {
        id: headRight
        anchors.right: parent.right
        anchors.rightMargin: fm.px(16)
        anchors.verticalCenter: parent.verticalCenter
        spacing: fm.px(4)
        Seg {
            anchors.verticalCenter: parent.verticalCenter
            cellW: fm.px(42)
            current: fm.layoutMode
            options: [
                { value: "board", icon: "dashboard", tip: fm.tx("Tablero: filas y columnas", "Board: rows and columns") },
                { value: "miller", icon: "view_column", tip: fm.tx("Vertical tipo yazi (Ctrl+M)", "Yazi-style columns (Ctrl+M)") }
            ]
            onPicked: (v) => { fm.layoutMode = v; Qt.callLater(fm.refocus); }
        }
        Item { width: 6; height: 1 }
        AppIconBtn {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "vertical_split"
            tip: fm.tx("Doble panel (F3)", "Dual pane (F3)")
            active: !!fm.curPage && fm.curPage.dual
            onClicked: if (fm.curPage) fm.curPage.dual = !fm.curPage.dual
        }
        AppIconBtn {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "info"
            tip: fm.tx("Propiedades (Ctrl+I)", "Properties (Ctrl+I)")
            active: fm.showDetails
            onClicked: fm.showDetails = !fm.showDetails
        }
        Item { width: 4; height: 1 }
        Rectangle {
            id: closeBtn
            anchors.verticalCenter: parent.verticalCenter
            width: fm.px(40)
            height: fm.px(40)
            radius: fm.rc(width / 2)
            color: closeHov.hovered ? fm.ga(fm.cError, 0.16) : "transparent"
            Behavior on color { ColorAnimation { duration: fm.themeSwitching ? 0 : 220; easing.type: Easing.OutCubic } }
            Glyph {
                anchors.centerIn: parent
                text: "close"
                size: fm.px(20)
                color: closeHov.hovered ? fm.cError : fm.cOnSurfVar
                Behavior on color { ColorAnimation { duration: fm.themeSwitching ? 0 : 220 } }
            }
            HoverHandler { id: closeHov; cursorShape: Qt.PointingHandCursor }
            MouseArea { anchors.fill: parent; onClicked: fm.closeWin() }
        }
    }
}
