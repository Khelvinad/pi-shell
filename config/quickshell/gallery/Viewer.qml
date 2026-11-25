import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtMultimedia
import "../appkit"
import "../ui" as RcUi

Rectangle {
    id: viewer
    required property var gal
    property alias viewVideo: viewVideo
    property alias viewImg: viewImg
    property alias viewTop: viewTop
    anchors.fill: parent
    visible: gal.viewing
    z: 60
    color: "black"
    focus: false

    readonly property bool isVid: gal.viewItem !== null && gal.viewItem.k === "video"

    Item {
        id: viewImgBox
        anchors.fill: parent
        visible: !viewer.isVid
        clip: true
        Image {
            id: viewImg
            width: parent.width; height: parent.height
            source: gal.viewItem && !viewer.isVid ? gal.fileUrl(gal.viewItem.p) : ""
            sourceSize: Qt.size(Math.round(viewImgBox.width * 2), Math.round(viewImgBox.height * 2))
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            autoTransform: true
            smooth: true
            mipmap: true
            transform: [
                Scale { origin.x: viewImg.width / 2; origin.y: viewImg.height / 2; xScale: gal.vZoom; yScale: gal.vZoom },
                Translate { x: gal.vPanX; y: gal.vPanY }
            ]
        }
        Glyph { anchors.centerIn: parent; visible: viewImg.status === Image.Loading; text: "hourglass_empty"; size: 40; color: Qt.rgba(1, 1, 1, 0.5) }
        MouseArea {
            anchors.fill: parent
            property real lx: 0
            property real ly: 0
            property bool moved: false
            cursorShape: gal.vZoom > 1 ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.ArrowCursor
            onPressed: (m) => { lx = m.x; ly = m.y; moved = false; }
            onPositionChanged: (m) => {
                if (!pressed || gal.vZoom <= 1) return;
                gal.vPanX += m.x - lx; gal.vPanY += m.y - ly;
                lx = m.x; ly = m.y; moved = true;
            }
            onClicked: if (!moved) gal.viewChrome = !gal.viewChrome
            onDoubleClicked: (m) => {
                if (gal.vZoom > 1) { gal.resetZoom(); return; }
                gal.vZoom = 2.5;
                gal.vPanX = (width / 2 - m.x) * 1.5;
                gal.vPanY = (height / 2 - m.y) * 1.5;
            }
            onWheel: (w) => {
                var f = w.angleDelta.y > 0 ? 1.15 : (w.angleDelta.y < 0 ? 1 / 1.15 : 1);
                var nz = Math.max(1, Math.min(8, gal.vZoom * f));
                var cx = w.x - width / 2 - gal.vPanX, cy = w.y - height / 2 - gal.vPanY;
                gal.vPanX -= cx * (nz / gal.vZoom - 1);
                gal.vPanY -= cy * (nz / gal.vZoom - 1);
                gal.vZoom = nz;
                if (nz <= 1.001) { gal.vPanX = 0; gal.vPanY = 0; }
            }
        }
    }

    VideoOutput {
        id: viewVideo
        anchors.fill: parent
        anchors.bottomMargin: gal.viewChrome ? gal.px(84) : 0
        visible: viewer.isVid
        fillMode: VideoOutput.PreserveAspectFit
        MouseArea {
            anchors.fill: parent
            onClicked: { if (gal.viewPlayer.playbackState === MediaPlayer.PlayingState) gal.viewPlayer.pause(); else gal.viewPlayer.play(); }
            onDoubleClicked: gal.viewChrome = !gal.viewChrome
        }
    }
    Rectangle {
        visible: viewer.isVid && gal.viewPlayer.playbackState !== MediaPlayer.PlayingState
        anchors.centerIn: viewVideo
        width: gal.px(72); height: width; radius: gal.rc(width / 2)
        color: Qt.rgba(0, 0, 0, 0.5)
        Glyph { anchors.centerIn: parent; text: "play_arrow"; size: gal.px(44); color: "white" }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: gal.viewPlayer.play() }
    }

    IconBtn {
        visible: gal.viewChrome && gal.viewIndex > 0
        anchors.left: parent.left; anchors.leftMargin: gal.px(14)
        anchors.verticalCenter: parent.verticalCenter
        onDark: true; glyph: "chevron_left"; gsize: 30
        width: gal.px(48); height: width
        color: Qt.rgba(0, 0, 0, 0.4)
        onClicked: gal.viewStep(-1)
    }
    IconBtn {
        visible: gal.viewChrome && gal.viewIndex < gal.viewList.length - 1
        anchors.right: parent.right; anchors.rightMargin: gal.px(14) + (gal.viewInfo ? infoPanel.width : 0)
        anchors.verticalCenter: parent.verticalCenter
        onDark: true; glyph: "chevron_right"; gsize: 30
        width: gal.px(48); height: width
        color: Qt.rgba(0, 0, 0, 0.4)
        onClicked: gal.viewStep(1)
    }

    Rectangle {
        id: viewTop
        visible: gal.viewChrome
        width: parent.width; height: gal.px(64)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.65) }
            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0) }
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: gal.px(10); anchors.rightMargin: gal.px(10)
            spacing: gal.px(4)
            IconBtn { onDark: true; glyph: "arrow_back"; onClicked: gal.closeViewer() }
            Column {
                Layout.fillWidth: true
                Layout.leftMargin: gal.px(6)
                Text {
                    width: parent.width
                    text: gal.viewItem ? gal.viewItem.n : ""
                    font.family: gal.fontB; font.pixelSize: gal.px(14); font.weight: Font.DemiBold
                    color: "white"; elide: Text.ElideMiddle; RcUi.Marquee {}
                }
                Text {
                    width: parent.width
                    text: gal.viewItem ? gal.fullDate(gal.viewItem.tid ? gal.viewItem.del : gal.viewItem.m) + (gal.viewItem.tid ? "  ·  " + gal.tx("en la papelera", "in trash") : "") : ""
                    font.family: gal.fontB; font.pixelSize: gal.px(12)
                    color: Qt.rgba(1, 1, 1, 0.7); elide: Text.ElideRight; RcUi.Marquee {}
                }
            }
            IconBtn { visible: gal.viewItem && !gal.viewItem.tid; onDark: true; glyph: "edit"; onClicked: gal.editCurrent() }
            IconBtn { visible: gal.viewItem && !gal.viewItem.tid && !viewer.isVid; onDark: true; glyph: "content_copy"; onClicked: gal.copyImage(gal.viewItem) }
            IconBtn { visible: gal.viewItem && !gal.viewItem.tid; onDark: true; glyph: "open_in_new"; onClicked: gal.openExternal(gal.viewItem) }
            IconBtn { visible: gal.viewItem && !gal.viewItem.tid; onDark: true; glyph: "folder_open"; onClicked: gal.showInFolder(gal.viewItem) }
            IconBtn { visible: gal.viewItem && !!gal.viewItem.tid; onDark: true; glyph: "restore_from_trash"; onClicked: { gal.restoreAct([gal.viewItem]); gal.closeViewer(); } }
            IconBtn { onDark: true; glyph: "info"; active: gal.viewInfo; onClicked: gal.viewInfo = !gal.viewInfo }
            IconBtn { onDark: true; glyph: gal.viewItem && gal.viewItem.tid ? "delete_forever" : "delete"; onClicked: gal.viewTrashCurrent() }
        }
    }

    Rectangle {
        visible: viewer.isVid && gal.viewChrome
        anchors.bottom: parent.bottom
        width: parent.width; height: gal.px(84)
        color: Qt.rgba(0, 0, 0, 0.6)
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: gal.px(16); anchors.rightMargin: gal.px(16)
            spacing: gal.px(12)
            IconBtn {
                onDark: true; gsize: 28
                glyph: gal.viewPlayer.playbackState === MediaPlayer.PlayingState ? "pause" : "play_arrow"
                onClicked: { if (gal.viewPlayer.playbackState === MediaPlayer.PlayingState) gal.viewPlayer.pause(); else gal.viewPlayer.play(); }
            }
            Text {
                text: gal.fmtDur(gal.viewPlayer.position / 1000)
                font.family: gal.fontB; font.pixelSize: gal.px(12); color: "white"
            }
            Slider {
                id: viewSeek
                Layout.fillWidth: true
                from: 0; to: Math.max(1, gal.viewPlayer.duration)
                value: pressed ? value : gal.viewPlayer.position
                onMoved: gal.viewPlayer.setPosition(Math.round(value))
                background: Rectangle {
                    x: viewSeek.leftPadding; y: viewSeek.topPadding + viewSeek.availableHeight / 2 - height / 2
                    width: viewSeek.availableWidth; height: gal.px(4); radius: gal.rc(2)
                    color: Qt.rgba(1, 1, 1, 0.25)
                    Rectangle { width: viewSeek.visualPosition * parent.width; height: parent.height; radius: gal.rc(2); color: gal.cPrimary }
                }
                handle: Rectangle {
                    x: viewSeek.leftPadding + viewSeek.visualPosition * (viewSeek.availableWidth - width)
                    y: viewSeek.topPadding + viewSeek.availableHeight / 2 - height / 2
                    width: gal.px(14); height: width; radius: gal.rc(width / 2)
                    color: gal.cPrimary
                }
            }
            Text {
                text: gal.fmtDur(gal.viewPlayer.duration / 1000)
                font.family: gal.fontB; font.pixelSize: gal.px(12); color: "white"
            }
            IconBtn {
                onDark: true
                glyph: gal.viewAudio.muted ? "volume_off" : "volume_up"
                onClicked: gal.viewAudio.muted = !gal.viewAudio.muted
            }
        }
    }

    ViewerInfo { id: infoPanel; gal: viewer.gal; viewer: viewer }
}
