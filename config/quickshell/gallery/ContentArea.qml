import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Item {
    id: content
    property alias gridView: gridView
    required property var gal
    anchors.top: gal.header.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: gal.navBar.top

    ListView {
        RcUi.RoundClip { target: gridView }
        id: gridView
        anchors.fill: parent
        visible: gal.page === "photos" || gal.album !== null
        clip: true
        model: gal.rows
        boundsBehavior: Flickable.StopAtBounds
        reuseItems: true
        cacheBuffer: gal.px(800)
        bottomMargin: gal.px(16)
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        delegate: Item {
            id: rowDel
            required property var modelData
            required property int index
            width: gridView.width
            height: modelData.h ? gal.px(modelData.first ? 40 : 52) : gal.cell + gal.px(3)
            Text {
                visible: rowDel.modelData.h
                x: gal.px(18)
                anchors.bottom: parent.bottom
                anchors.bottomMargin: gal.px(10)
                text: rowDel.modelData.h ? rowDel.modelData.label : ""
                font.family: gal.fontA; font.pixelSize: gal.px(15); font.weight: Font.DemiBold
                color: gal.cOnSurface
            }
            Row {
                visible: !rowDel.modelData.h
                x: gal.px(16)
                spacing: gal.px(3)
                Repeater {
                    model: rowDel.modelData.h ? [] : rowDel.modelData.items
                    delegate: Item {
                        id: tile
                        required property var modelData
                        readonly property var it: modelData.it
                        readonly property bool isVid: it.k === "video"
                        readonly property var vt: isVid ? gal.videoThumb(it) : null
                        readonly property bool sel: gal.isSel(it.p)
                        width: gal.cell
                        height: gal.cell
                        Rectangle { anchors.fill: parent; color: gal.ga(gal.cOnSurfVar, 0.08) }
                        Image {
                            id: tileImg
                            anchors.fill: parent
                            anchors.margins: tile.sel ? gal.px(10) : 0
                            Behavior on anchors.margins { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                            source: tile.isVid ? (tile.vt && tile.vt.path ? gal.fileUrl(tile.vt.path) : "") : gal.fileUrl(tile.it.p)
                            sourceSize: Qt.size(Math.round(gal.cell * 1.25), Math.round(gal.cell * 1.25))
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            autoTransform: true
                            smooth: true
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 180 } }
                        }
                        Glyph {
                            anchors.centerIn: parent
                            visible: tileImg.status !== Image.Ready
                            text: tile.isVid ? "movie" : "image"
                            size: gal.px(26)
                            color: gal.ga(gal.cOnSurfVar, 0.4)
                        }
                        Rectangle {
                            visible: tile.isVid
                            anchors.right: parent.right; anchors.top: parent.top
                            anchors.margins: gal.px(6)
                            height: gal.px(22); width: vdRow.width + gal.px(12); radius: gal.rc(height / 2)
                            color: Qt.rgba(0, 0, 0, 0.55)
                            Row {
                                id: vdRow
                                anchors.centerIn: parent
                                spacing: 2
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tile.vt && tile.vt.dur ? gal.fmtDur(tile.vt.dur) : ""
                                    visible: text !== ""
                                    font.family: gal.fontB; font.pixelSize: gal.px(11); font.weight: Font.DemiBold
                                    color: "white"
                                }
                                Glyph { anchors.verticalCenter: parent.verticalCenter; text: "play_arrow"; size: gal.px(15); color: "white" }
                            }
                        }
                        Rectangle {
                            visible: gal.selecting
                            x: gal.px(6); y: gal.px(6)
                            width: gal.px(22); height: width; radius: gal.rc(width / 2)
                            color: tile.sel ? gal.cPrimary : Qt.rgba(0, 0, 0, 0.3)
                            border.width: tile.sel ? 0 : 2
                            border.color: "white"
                            Glyph { anchors.centerIn: parent; visible: tile.sel; text: "check"; size: gal.px(16); color: gal.cOnPrimary }
                        }
                        Rectangle { anchors.fill: parent; color: "white"; opacity: tileHov.hovered && !gal.selecting ? 0.07 : 0 }
                        HoverHandler { id: tileHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            pressAndHoldInterval: 450
                            onPressAndHold: gal.toggleSel(tile.it.p)
                            onClicked: (m) => {
                                if (m.button === Qt.RightButton || (m.modifiers & Qt.ControlModifier) || gal.selecting) { gal.toggleSel(tile.it.p); return; }
                                gal.openViewer(gal.currentList, tile.modelData.i);
                            }
                        }
                    }
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: (w) => {
                if (w.modifiers & Qt.ControlModifier) {
                    if (w.angleDelta.y > 0) gal.zoom = Math.min(3, gal.zoom + 1); else if (w.angleDelta.y < 0) gal.zoom = Math.max(0, gal.zoom - 1);
                    w.accepted = true;
                } else w.accepted = false;
            }
        }
    }

    Column {
        anchors.centerIn: parent
        visible: gridView.visible && gal.currentList.length === 0 && !gal.scanning
        spacing: gal.px(10)
        Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: gal.inTrash ? "delete" : "photo_library"; size: gal.px(56); color: gal.ga(gal.cOnSurfVar, 0.45) }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: gal.inTrash ? gal.tx("La papelera está vacía", "The trash is empty") : gal.tx("No hay fotos ni vídeos aquí", "No photos or videos here")
            font.family: gal.fontB; font.pixelSize: gal.px(14)
            color: gal.cMuted
        }
    }

    GridView {
        RcUi.RoundClip { target: albumGrid }
        id: albumGrid
        anchors.fill: parent
        anchors.leftMargin: gal.px(12)
        anchors.rightMargin: gal.px(12)
        visible: gal.page === "albums" && gal.album === null
        clip: true
        model: gal.albums
        boundsBehavior: Flickable.StopAtBounds
        readonly property int acols: Math.max(2, Math.floor(width / gal.px(190)))
        cellWidth: width / acols
        cellHeight: cellWidth + gal.px(52)
        topMargin: gal.px(6)
        bottomMargin: gal.px(16)
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        delegate: Item {
            id: alDel
            required property var modelData
            width: albumGrid.cellWidth
            height: albumGrid.cellHeight
            readonly property var cov: modelData.cover
            readonly property var cvt: cov && cov.k === "video" ? gal.videoThumb(cov) : null
            Item {
                id: alCover
                x: gal.px(6); y: gal.px(6)
                width: parent.width - gal.px(12)
                height: width
                Rectangle { anchors.fill: parent; radius: gal.rc(gal.px(18)); color: gal.ga(gal.cOnSurfVar, 0.08) }
                RoundImg {
                    anchors.fill: parent
                    radius: gal.rc(gal.px(18))
                    visible: !!alDel.cov
                    sourceSize: Qt.size(Math.round(width * 1.2), Math.round(height * 1.2))
                    source: !alDel.cov ? "" : (alDel.cov.k === "video" ? (alDel.cvt && alDel.cvt.path ? gal.fileUrl(alDel.cvt.path) : "") : gal.fileUrl(alDel.cov.p))
                }
                Glyph {
                    anchors.centerIn: parent
                    visible: !alDel.cov
                    text: alDel.modelData.icon || "folder"
                    size: gal.px(44)
                    color: gal.ga(gal.cOnSurfVar, 0.45)
                }
                Rectangle {
                    visible: !!alDel.modelData.icon && !!alDel.cov
                    anchors.left: parent.left; anchors.bottom: parent.bottom
                    anchors.margins: gal.px(8)
                    width: gal.px(32); height: width; radius: gal.rc(width / 2)
                    color: Qt.rgba(0, 0, 0, 0.5)
                    Glyph { anchors.centerIn: parent; text: alDel.modelData.icon || ""; size: gal.px(18); color: "white" }
                }
                Rectangle { anchors.fill: parent; radius: gal.rc(gal.px(18)); color: "white"; opacity: alHov.hovered ? 0.07 : 0 }
                HoverHandler { id: alHov; cursorShape: Qt.PointingHandCursor }
                MouseArea { anchors.fill: parent; onClicked: gal.openAlbum(alDel.modelData) }
            }
            Text {
                anchors.top: alCover.bottom; anchors.topMargin: gal.px(8)
                x: gal.px(8); width: parent.width - gal.px(16)
                text: alDel.modelData.title
                font.family: gal.fontB; font.pixelSize: gal.px(14); font.weight: Font.DemiBold
                color: gal.cOnSurface
                elide: Text.ElideRight; RcUi.Marquee {}
            }
            Text {
                anchors.top: alCover.bottom; anchors.topMargin: gal.px(28)
                x: gal.px(8)
                text: alDel.modelData.count + " " + (alDel.modelData.count === 1 ? gal.tx("elemento", "item") : gal.tx("elementos", "items"))
                font.family: gal.fontB; font.pixelSize: gal.px(12)
                color: gal.cMuted
            }
        }
    }
}
