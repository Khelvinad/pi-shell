import QtQuick
import "../ui"

Item {
    id: lsc
    property real fontSize: 13
    property real activeScale: 1.2
    property color activeColor: m3.primary
    property color textColor: pal.colorOnSurface
    property color dimColor: pal.muted
    property int align: Text.AlignLeft
    property string fontFamily: globalState.fontPrimary
    property real centerAt: 0.42
    property real fadeEdge: 0.22
    property bool clickToSeek: true
    property bool showEmpty: true
    readonly property var lines: globalState.mediaLyrics
    readonly property bool synced: globalState.mediaLyricsSynced
    readonly property int cur: synced ? globalState.mediaLyricIndex : -1
    clip: true
    readonly property int motionMs: 380
    property real fVel: 0
    property real fPos: 0
    property bool fOn: false
    // Uses the rows' final heights so a shrinking line can't pull the target back mid-move
    function fTarget() {
        var c = Math.max(0, cur), it = lscList.itemAtIndex(c);
        if (!it) return NaN;
        var y = it.y;
        for (var j = Math.max(0, c - 4); j < c; j++) { var a = lscList.itemAtIndex(j); if (a) y += a.finalH - a.height; }
        var minY = lscList.originY - lscList.topMargin;
        var maxY = Math.max(minY, lscList.originY + lscList.contentHeight + lscList.bottomMargin - lscList.height);
        return Math.max(minY, Math.min(maxY, y + it.finalH / 2 - lscList.height * lsc.centerAt));
    }
    function userBusy() { return lscList.dragging || lscList.flicking || lscHold.running; }
    function follow(instant) {
        if (!synced || userBusy()) { fOn = false; return; }
        var i = Math.max(0, cur);
        if (!lscList.itemAtIndex(i)) { lscList.positionViewAtIndex(i, ListView.Center); if (!lscList.itemAtIndex(i)) return; }
        var to = fTarget();
        if (instant || Math.abs(to - lscList.contentY) > lscList.height * 1.5) { lscList.contentY = to; fVel = 0; }
        if (!fOn) fPos = lscList.contentY;
        fOn = true;
    }
    FrameAnimation {
        running: lsc.fOn && lsc.visible
        onTriggered: {
            if (lsc.userBusy()) { lsc.fOn = false; lsc.fVel = 0; return; }
            var to = lsc.fTarget();
            if (isNaN(to)) return;
            if (Math.abs(lscList.contentY - lsc.fPos) > 2) lsc.fPos = lscList.contentY;
            var dt = Math.min(frameTime, 1 / 30), w = 11;
            var x = lsc.fPos - to, v = lsc.fVel;
            v += (-w * w * x - 2 * w * v) * dt;
            x += v * dt;
            if (Math.abs(x) < 0.3 && Math.abs(v) < 6) { lsc.fPos = to; lscList.contentY = to; lsc.fVel = 0; lsc.fOn = false; return; }
            lsc.fPos = to + x; lscList.contentY = lsc.fPos; lsc.fVel = v;
        }
    }
    onCurChanged: follow(false)
    onLinesChanged: Qt.callLater(function () { lscHold.stop(); lscList.positionViewAtBeginning(); lsc.follow(true); })
    onHeightChanged: Qt.callLater(function () { lsc.follow(true); })
    Timer { id: lscHold; interval: 2500; onTriggered: lsc.follow(false) }
    ListView {
        id: lscList
        anchors.fill: parent
        visible: lsc.lines.length > 0
        model: lsc.lines.length
        spacing: Math.round(lsc.fontSize * 0.6)
        boundsBehavior: Flickable.StopAtBounds
        topMargin: lsc.synced ? lsc.height * lsc.centerAt : 4
        bottomMargin: lsc.synced ? lsc.height * (1 - lsc.centerAt) : 4
        onMovementStarted: { lsc.fOn = false; lsc.fVel = 0; lscHold.restart(); }
        onContentHeightChanged: if (lsc.synced && !lsc.userBusy()) lsc.fOn = true
        onMovementEnded: lscHold.restart()
        delegate: Item {
            id: lscRow
            required property int index
            readonly property var line: lsc.lines[index] || ({ s: "" })
            readonly property bool isCur: index === lsc.cur
            readonly property bool past: lsc.synced && lsc.cur >= 0 && index < lsc.cur
            readonly property real vy: y - lscList.contentY
            readonly property real edge: Math.max(0, Math.min(1, Math.min(vy + height, lscList.height - vy) / Math.max(1, lscList.height * lsc.fadeEdge)))
            width: lscList.width
            readonly property string subText: (isCur || !lsc.synced) && lscRow.line.s !== "" ? globalState.lyricSubAt(index) : ""
            property string subShown: ""
            onSubTextChanged: if (subText !== "") subShown = subText
            property real subVis: subText !== "" ? 1 : 0
            Behavior on subVis { NumberAnimation { duration: lsc.motionMs; easing.type: Easing.OutCubic } }
            readonly property real subH: (lscSub.implicitHeight + Math.round(lsc.fontSize * 0.25)) * subVis
            readonly property real finalH: lscTxt.implicitHeight * (isCur ? lsc.activeScale : 1)
                + (subText !== "" ? lscSub.implicitHeight + Math.round(lsc.fontSize * 0.25) : 0)
            height: lscTxt.implicitHeight * (isCur ? lsc.activeScale : 1) + subH
            Behavior on height { NumberAnimation { duration: lsc.motionMs; easing.type: Easing.OutCubic } }
            opacity: edge * (!lsc.synced ? 1 : (isCur ? 1 : (past ? 0.42 : 0.68)))
            Behavior on opacity { NumberAnimation { duration: lsc.motionMs; easing.type: Easing.OutCubic } }
            Text {
                id: lscTxt
                width: lscRow.width / lsc.activeScale
                x: lsc.align === Text.AlignHCenter ? (lscRow.width - width) / 2 : (lsc.align === Text.AlignRight ? lscRow.width - width : 0)
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -lscRow.subH / 2
                horizontalAlignment: lsc.align
                text: lscRow.line.s !== "" ? globalState.lyricShown(lscRow.index) : "♪"
                wrapMode: Text.WordWrap
                font.family: lsc.fontFamily
                font.pixelSize: Math.max(7, Math.round(lsc.fontSize))
                font.weight: lscRow.isCur ? Font.Black : Font.DemiBold
                color: lscRow.isCur ? lsc.activeColor : (lsc.synced ? lsc.dimColor : lsc.textColor)
                Behavior on color { ColorAnimation { duration: m3.themeSwitching ? 0 : lsc.motionMs; easing.type: Easing.OutCubic } }
                scale: lscRow.isCur ? lsc.activeScale : 1
                Behavior on scale { NumberAnimation { duration: lsc.motionMs; easing.type: Easing.OutCubic } }
                transformOrigin: lsc.align === Text.AlignHCenter ? Item.Center : (lsc.align === Text.AlignRight ? Item.Right : Item.Left)
            }
            Text {
                id: lscSub
                width: lscRow.width
                y: lscRow.height - lscRow.subH + Math.round(lsc.fontSize * 0.25)
                visible: lscRow.subVis > 0.01
                opacity: lscRow.subVis * 0.8
                horizontalAlignment: lsc.align
                text: lscRow.subShown
                wrapMode: Text.WordWrap
                font.family: globalState.fontSecondary
                font.pixelSize: Math.max(7, Math.round(lsc.fontSize * 0.78))
                font.italic: true
                color: lscRow.isCur ? lsc.activeColor : lsc.textColor
            }
            MouseArea {
                anchors.fill: parent
                enabled: lsc.clickToSeek && lsc.synced
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: { lscHold.stop(); audioPlayer.seekAbsolute(Math.max(0, lscRow.line.t)); }
            }
        }
    }
    Column {
        anchors.centerIn: parent
        visible: lsc.showEmpty && lsc.lines.length === 0
        spacing: 8
        ELoading {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: globalState.mediaLyricsLoading
            running: visible
            size: Math.max(24, Math.min(44, lsc.fontSize * 3))
        }
        EmptyHint {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !globalState.mediaLyricsLoading
            key: globalState.mediaTitle
            text: globalState.mediaTitle === "" ? tr("no_media_playing") : tr("lyrics_none")
            fontSize: Math.max(9, Math.round(lsc.fontSize * 0.9))
            shapeSize: Math.max(12, lsc.fontSize * 1.4)
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: globalState.mediaLyricsLoading
            text: tr("lyrics_searching")
            font.family: globalState.fontSecondary; font.pixelSize: Math.max(8, Math.round(lsc.fontSize * 0.85))
            color: pal.muted
        }
    }
}
