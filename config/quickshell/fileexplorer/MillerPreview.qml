import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Rectangle {
    id: mcol3
    required property var fm
    required property var pane
    x: pane.millerBox.w1 + pane.millerBox.w2
    width: pane.millerBox.width - x
    height: parent.height
    radius: fm.rc(16)
    color: fm.ga(fm.cOnSurfVar, 0.03)
    clip: true
    readonly property var e: pane.curItem
    readonly property bool isDir: !!e && e.d
    readonly property bool img: fm.isImage(e)
    readonly property string th: (e && !img && !isDir) ? fm.thumbFor(e) : ""

    ListView {
        RcUi.RoundClip { target: prevList }
        id: prevList
        anchors.fill: parent
        anchors.margins: 4
        visible: mcol3.isDir
        interactive: false
        clip: true
        model: visible ? pane.prevItems : null
        ScrollBar.vertical: AppScrollBar {}
        delegate: MRow {
            required property var modelData
            width: prevList.width
            entry: modelData
            focused: false
            clickable: true
            onClicked: { pane.activate(); pane.go(mcol3.e.p, { focus: modelData.p }); }
        }
    }
    WheelCatcher { flick: prevList; enabled: prevList.visible }
    Text {
        anchors.centerIn: parent
        visible: mcol3.isDir && !pane.prevLoading && pane.prevItems.length === 0
        text: fm.tx("Carpeta vacía", "Empty folder")
        font.family: fm.fontB
        font.pixelSize: fm.px(12)
        color: fm.cMuted
    }

    Item {
        id: pv
        visible: !!mcol3.e && !mcol3.isDir
        anchors.fill: parent
        anchors.margins: 12
        readonly property real topH: height - pvInfo.height - 12
        Image {
            id: pvImg
            width: parent.width
            height: pv.topH
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
            mipmap: true
            source: !pv.visible ? "" : (mcol3.img ? fm.fileUrl(mcol3.e.p) : mcol3.th)
            sourceSize: Qt.size(1200, 1200)
            visible: status === Image.Ready
        }
        Flickable {
            RcUi.RoundClip { target: pvText }
            id: pvText
            width: parent.width
            height: pv.topH
            visible: pane.peekText !== "" && !pvImg.visible
            interactive: false
            clip: true
            contentHeight: pvT.height
            Text {
                id: pvT
                width: pvText.width
                text: pane.peekText
                textFormat: Text.PlainText
                wrapMode: Text.WrapAnywhere
                font.family: fm.mono
                font.pixelSize: fm.px(11)
                color: fm.cOnSurfVar
            }
        }
        WheelCatcher { flick: pvText; enabled: pvText.visible }
        FileIcon {
            x: (parent.width - width) / 2
            y: Math.max(0, (pv.topH - height) / 2)
            visible: !pvImg.visible && !pvText.visible
            entry: mcol3.e
            size: fm.px(104)
            thumb: false
        }
        Column {
            id: pvInfo
            anchors.bottom: parent.bottom
            width: parent.width
            spacing: 3
            Text {
                width: parent.width
                text: mcol3.e ? mcol3.e.n : ""
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 3
                elide: Text.ElideRight; RcUi.Marquee {}
                font.family: fm.fontA
                font.pixelSize: fm.px(13.5)
                font.weight: Font.DemiBold
                color: fm.cOnSurface
            }
            Text {
                width: parent.width
                text: !mcol3.e ? "" : fm.typeLabel(mcol3.e) + "  ·  " + fm.fmtSize(mcol3.e.s)
                elide: Text.ElideRight; RcUi.Marquee {}
                font.family: fm.fontB
                font.pixelSize: fm.px(11.5)
                color: fm.cOnSurfVar
            }
            Text {
                width: parent.width
                text: !mcol3.e ? "" : (pane.isTrash ? fm.tx("Eliminado ", "Deleted ") + fm.fmtDate(mcol3.e.del) + "  ·  " + fm.prettyPath(mcol3.e.orig || "")
                                                     : fm.tx("Modificado ", "Modified ") + fm.fmtDate(mcol3.e.m))
                elide: Text.ElideMiddle; RcUi.Marquee {}
                font.family: fm.fontB
                font.pixelSize: fm.px(11.5)
                color: fm.cMuted
            }
            Text {
                bottomPadding: 2
                text: mcol3.e ? "-" + mcol3.e.perm : ""
                font.family: fm.mono
                font.pixelSize: fm.px(11)
                color: fm.cMuted
            }
        }
    }
}
