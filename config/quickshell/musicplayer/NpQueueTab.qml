import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Item {
    required property var mp
    required property var playerPage
    anchors.fill: parent
    visible: mp.panelTab === "queue"
    Item {
        id: qHead
        width: parent.width
        height: mp.px(46)
        Text {
            anchors.left: parent.left; anchors.leftMargin: mp.px(8)
            anchors.right: qBtns.left; anchors.rightMargin: mp.px(8)
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight; RcUi.Marquee {}
            text: mp.queue.length ? (mp.queueLabel ? mp.tx("Reproduciendo desde «", "Playing from “") + mp.queueLabel + mp.tx("»", "”") : mp.songsLabel(mp.queue.length)) : mp.tx("Nada en cola", "Nothing queued")
            font.family: mp.fontB; font.pixelSize: mp.px(14); font.weight: Font.Medium
            color: mp.cOnSurfVar
        }
        Row {
            id: qBtns
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            IconBtn { mp: playerPage.mp; glyph: "playlist_add"; tip: mp.tx("Guardar la cola como lista", "Save queue as playlist"); enabled: mp.queue.length > 0; onClicked: mp.newPlaylistDlg(mp.queue.slice()) }
            IconBtn { mp: playerPage.mp; glyph: "open_in_full"; tip: mp.tx("Gestionar la cola", "Manage queue"); onClicked: mp.go("queue") }
            IconBtn { mp: playerPage.mp; glyph: "clear_all"; tip: mp.tx("Vaciar la cola", "Clear queue"); enabled: mp.queue.length > 0; onClicked: mp.clearQueue() }
        }
    }
    ListView {
        RcUi.RoundClip { target: upNext }
        id: upNext
        anchors.top: qHead.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        model: { var _q = mp.queueRev, _r = mp.libRev; return mp.queue.slice(0, 400); }
        function focusCur() { if (mp.qIndex >= 0 && count > 0) positionViewAtIndex(Math.max(0, mp.qIndex - 1), ListView.Beginning); }
        Connections {
            target: mp
            function onQIndexChanged() { Qt.callLater(upNext.focusCur); }
            function onPlayerOpenChanged() { if (mp.playerOpen) Qt.callLater(upNext.focusCur); }
            function onPanelTabChanged() { if (mp.panelTab === "queue") Qt.callLater(upNext.focusCur); }
        }
        Component.onCompleted: Qt.callLater(focusCur)
        delegate: Rectangle {
            id: unr
            required property var modelData
            required property int index
            readonly property var tr: mp.trackOf(modelData)
            readonly property bool isCur: index === mp.qIndex
            width: upNext.width
            height: mp.px(58)
            radius: mp.rc(mp.px(16))
            color: unr.isCur ? mp.ga(mp.cPrimary, 0.12) : (unrHov.hovered ? mp.hovCol : "transparent")
            Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : 120 } }
            Cover {
                id: unrArt
                mp: playerPage.mp
                x: mp.px(8); anchors.verticalCenter: parent.verticalCenter
                width: mp.px(42); height: width; r: mp.px(12)
                src: unr.tr ? unr.tr.art : ""
                Rectangle {
                    anchors.fill: parent; radius: parent.r
                    color: Qt.rgba(0, 0, 0, 0.5)
                    visible: unr.isCur || unrHov.hovered
                    EqBars { mp: playerPage.mp; anchors.centerIn: parent; visible: unr.isCur && !unrHov.hovered; live: mp.playing }
                    Glyph { anchors.centerIn: parent; visible: unrHov.hovered; text: unr.isCur && mp.playing ? "pause" : "play_arrow"; size: mp.px(22); color: "white" }
                }
            }
            Column {
                anchors.left: unrArt.right; anchors.leftMargin: mp.px(12)
                anchors.right: unrDur.left; anchors.rightMargin: mp.px(8)
                anchors.verticalCenter: parent.verticalCenter
                Text { width: parent.width; text: unr.tr ? unr.tr.t : mp.baseName(unr.modelData); elide: Text.ElideRight; RcUi.Marquee {} font.family: mp.fontB; font.pixelSize: mp.px(14); font.weight: Font.Medium; color: unr.isCur ? mp.cPrimary : mp.cOnSurface }
                Text { width: parent.width; text: unr.tr ? mp.artistOf(unr.tr) : ""; elide: Text.ElideRight; RcUi.Marquee {} font.family: mp.fontB; font.pixelSize: mp.px(12); color: mp.cMuted }
            }
            Text {
                id: unrDur
                anchors.right: unrBtn.left; anchors.rightMargin: mp.px(2)
                anchors.verticalCenter: parent.verticalCenter
                text: unr.tr ? mp.fmtTime(unr.tr.dur) : ""
                font.family: mp.fontB; font.pixelSize: mp.px(12); color: mp.cMuted
            }
            IconBtn {
                id: unrBtn
                mp: playerPage.mp
                anchors.right: parent.right; anchors.rightMargin: mp.px(6)
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: mp.px(28); implicitHeight: mp.px(28); gsize: mp.px(16)
                opacity: unrHov.hovered && !unr.isCur ? 1 : 0
                enabled: !unr.isCur
                glyph: "close"; tip: mp.tx("Quitar de la cola", "Remove from queue")
                onClicked: mp.removeFromQueue([unr.index])
            }
            HoverHandler { id: unrHov; cursorShape: Qt.PointingHandCursor }
            MouseArea {
                anchors.fill: parent
                z: -1
                onClicked: { if (unr.isCur) mp.togglePlay(); else mp.loadIndex(unr.index, true, 0); }
            }
        }
        ScrollBar.vertical: AppScrollBar {}
    }
    WheelCatcher { flick: upNext }
    Text {
        anchors.centerIn: parent
        visible: upNext.count === 0
        width: parent.width - mp.px(32)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: mp.tx("La cola está vacía. Reproduce una canción, álbum o lista.", "The queue is empty. Play a song, album or playlist.")
        font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cMuted
    }
}
