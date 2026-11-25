import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Item {
    id: listBox
    property alias list: list
    required property var fm
    required property var pane
    anchors.fill: parent
    visible: !pane.miller && pane.view === "list"
    readonly property bool showLoc: pane.isTrash || pane.deepActive
    readonly property real wSize: fm.px(86)
    readonly property real wDate: fm.px(152)
    readonly property real wType: width > fm.px(720) ? fm.px(132) : 0
    readonly property real wPerm: (width > fm.px(960) && !pane.isTrash) ? fm.px(92) : 0
    readonly property real wLoc: showLoc ? Math.max(fm.px(140), width * 0.26) : 0
    readonly property real wName: width - 18 - wLoc - wSize - wDate - wType - wPerm
    readonly property real rowH: fm.px(34)
    Row {
        id: listHead
        x: 8
        width: parent.width - 8
        height: fm.px(28)
        HeadCell { width: listBox.wName; label: fm.tx("Nombre", "Name"); key: "name" }
        HeadCell { width: listBox.wLoc; visible: listBox.showLoc; label: pane.isTrash ? fm.tx("Ubicación original", "Original location") : fm.tx("Carpeta", "Folder") }
        HeadCell { width: listBox.wSize; label: fm.tx("Tamaño", "Size"); key: "size"; align: Text.AlignRight }
        HeadCell { width: listBox.wDate; label: pane.isTrash ? fm.tx("Eliminado", "Deleted") : fm.tx("Modificado", "Modified"); key: "mtime" }
        HeadCell { width: listBox.wType; visible: listBox.wType > 0; label: fm.tx("Tipo", "Type"); key: "type" }
        HeadCell { width: listBox.wPerm; visible: listBox.wPerm > 0; label: fm.tx("Permisos", "Permissions") }
    }
    Rectangle { y: listHead.height; width: parent.width; height: 1; color: fm.lineCol }
    ListView {
        RcUi.RoundClip { target: list }
        id: list
        anchors.fill: parent
        anchors.topMargin: listHead.height + 3
        interactive: false
        clip: true
        cacheBuffer: 600
        model: listBox.visible ? pane.items : null
        ScrollBar.vertical: AppScrollBar {}
        delegate: Item {
            id: ld
            required property var modelData
            required property int index
            width: list.width
            height: listBox.rowH
            readonly property bool sel: pane.selVer >= 0 && pane.selMap[modelData.p] === true
            readonly property bool isCur: pane.cur === index
            readonly property bool cutMark: fm.clipCut && fm.clipPaths.indexOf(modelData.p) >= 0
            opacity: cutMark ? 0.45 : (modelData.h ? 0.7 : 1)
            Rectangle {
                anchors.fill: parent
                anchors.topMargin: 1
                anchors.bottomMargin: 1
                radius: fm.rc(10)
                color: ldIn.dropHover ? fm.selStrong : ld.sel ? fm.selCol
                     : ((ldIn.hovered || ldHov.hovered) ? fm.hovCol : (ld.index % 2 ? fm.ga(fm.cOnSurfVar, 0.025) : "transparent"))
                border.width: ld.isCur && pane.keysFocused && pane.active ? 1 : 0
                border.color: fm.ga(fm.cPrimary, 0.6)
            }
            Row {
                x: 8
                height: parent.height
                Item {
                    width: listBox.wName
                    height: parent.height
                    FileIcon {
                        id: ldIco
                        x: 6
                        anchors.verticalCenter: parent.verticalCenter
                        entry: ld.modelData
                        size: fm.px(22)
                        tile: false
                    }
                    Text {
                        id: ldName
                        anchors.left: ldIco.right
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: ld.modelData.n
                        elide: Text.ElideMiddle; RcUi.Marquee {}
                        font.family: fm.fontB
                        font.pixelSize: fm.px(12.5)
                        font.weight: ld.sel ? Font.DemiBold : Font.Medium
                        color: fm.cOnSurface
                    }
                }
                Text {
                    visible: listBox.showLoc
                    width: listBox.wLoc
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: 8
                    rightPadding: 8
                    text: fm.prettyPath(pane.isTrash ? fm.dirName(ld.modelData.orig || "/") : fm.dirName(ld.modelData.p))
                    elide: Text.ElideMiddle; RcUi.Marquee {}
                    font.family: fm.fontB
                    font.pixelSize: fm.px(11.5)
                    color: fm.cMuted
                }
                Text {
                    width: listBox.wSize
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    rightPadding: 10
                    text: fm.subLabel(ld.modelData)
                    font.family: fm.fontB
                    font.pixelSize: fm.px(11.5)
                    color: fm.cOnSurfVar
                }
                Text {
                    width: listBox.wDate
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: 8
                    text: fm.fmtDate(pane.isTrash ? (ld.modelData.del || ld.modelData.m) : ld.modelData.m)
                    elide: Text.ElideRight; RcUi.Marquee {}
                    font.family: fm.fontB
                    font.pixelSize: fm.px(11.5)
                    color: fm.cOnSurfVar
                }
                Text {
                    visible: listBox.wType > 0
                    width: listBox.wType
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: 8
                    text: fm.typeLabel(ld.modelData)
                    elide: Text.ElideRight; RcUi.Marquee {}
                    font.family: fm.fontB
                    font.pixelSize: fm.px(11.5)
                    color: fm.cMuted
                }
                Text {
                    visible: listBox.wPerm > 0
                    width: listBox.wPerm
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: 8
                    text: (ld.modelData.d ? "d" : (ld.modelData.l ? "l" : "-")) + ld.modelData.perm
                    font.family: fm.mono
                    font.pixelSize: fm.px(11)
                    color: fm.cMuted
                }
            }
            HoverHandler { id: ldHov }
            EntryInput {
                id: ldIn
                owner: pane
                entry: ld.modelData
                index: ld.index
                anchors.fill: undefined
                x: 8
                y: 0
                height: ld.height
                width: Math.min(listBox.wName, 16 + ldIco.width + ldName.implicitWidth + 18)
            }
        }
        BandArea { view: list; owner: pane; mode: 1; rowH: listBox.rowH }
    }
    WheelCatcher { flick: list; enabled: listBox.visible }
}
