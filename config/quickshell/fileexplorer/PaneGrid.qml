import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

GridView {
    RcUi.RoundClip { target: grid }
    id: grid
    required property var fm
    required property var pane
    anchors.fill: parent
    visible: !pane.miller && pane.view !== "list"
    interactive: false
    clip: true
    cacheBuffer: 600
    readonly property bool compact: pane.view === "compact"
    readonly property real baseW: compact ? fm.px(232) : fm.px(116)
    readonly property int cols: Math.max(1, Math.floor(width / baseW))
    cellWidth: Math.floor(width / cols)
    cellHeight: compact ? fm.px(48) : fm.px(130)
    model: visible ? pane.items : null
    ScrollBar.vertical: AppScrollBar {}
    delegate: Item {
        id: gd
        required property var modelData
        required property int index
        width: grid.cellWidth
        height: grid.cellHeight
        readonly property bool sel: pane.selVer >= 0 && pane.selMap[modelData.p] === true
        readonly property bool isCur: pane.cur === index
        readonly property bool cutMark: fm.clipCut && fm.clipPaths.indexOf(modelData.p) >= 0
        opacity: cutMark ? 0.45 : (modelData.h ? 0.7 : 1)
        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: fm.rc(14)
            color: gdIn.dropHover ? fm.selStrong : gd.sel ? fm.selCol : (gdIn.hovered ? fm.hovCol : (gdHov.hovered ? fm.ga(fm.cOnSurfVar, 0.05) : "transparent"))
            border.width: gd.isCur && pane.keysFocused && pane.active ? 1 : 0
            border.color: fm.ga(fm.cPrimary, 0.6)
            Behavior on color { ColorAnimation { duration: fm.themeSwitching ? 0 : 140 } }
        }
        HoverHandler { id: gdHov }
        Column {
            id: gdCol
            visible: !grid.compact
            anchors.horizontalCenter: parent.horizontalCenter
            y: fm.px(10)
            spacing: fm.px(7)
            FileIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                entry: gd.modelData
                size: fm.px(64)
                thumb: !grid.compact
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, gd.width - 14)
                text: gd.modelData.n
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                maximumLineCount: 2
                elide: Text.ElideRight; RcUi.Marquee {}
                font.family: fm.fontB
                font.pixelSize: fm.px(12)
                font.weight: gd.sel ? Font.DemiBold : Font.Medium
                color: gd.sel ? fm.cOnSurface : fm.cOnSurfVar
            }
        }
        Item {
            visible: grid.compact
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 10
            FileIcon {
                id: gdcIco
                anchors.verticalCenter: parent.verticalCenter
                entry: gd.modelData
                size: fm.px(30)
                thumb: grid.compact
            }
            Column {
                anchors.left: gdcIco.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Text {
                    id: gdcName
                    width: parent.width
                    text: gd.modelData.n
                    elide: Text.ElideMiddle; RcUi.Marquee {}
                    font.family: fm.fontB
                    font.pixelSize: fm.px(12)
                    font.weight: gd.sel ? Font.DemiBold : Font.Medium
                    color: fm.cOnSurface
                }
                Text {
                    id: gdcSub
                    width: parent.width
                    text: fm.subLabel(gd.modelData)
                    elide: Text.ElideRight; RcUi.Marquee {}
                    font.family: fm.fontB
                    font.pixelSize: fm.px(10.5)
                    color: fm.cMuted
                }
            }
        }
        // only icon and name take the mouse; the rest starts a rubber band
        EntryInput {
            id: gdIn
            owner: pane
            entry: gd.modelData
            index: gd.index
            anchors.fill: undefined
            x: grid.compact ? 6 : gdCol.x - 6
            y: grid.compact ? 4 : gdCol.y - 6
            width: grid.compact ? Math.min(gd.width - 12, fm.px(30) + 34 + Math.max(gdcName.implicitWidth, gdcSub.implicitWidth))
                                : gdCol.width + 12
            height: grid.compact ? gd.height - 8 : gdCol.height + 12
        }
    }
    BandArea { view: grid; owner: pane; mode: 0 }
}
