import QtQuick
import QtQuick.Effects

ListView {
    id: fsLyr
    required property var mp
    required property var lyrFs
    anchors.fill: parent
    visible: mp.lyr.lines.length > 0
    model: lyrFs.visible ? mp.lyr.lines : []
    clip: true
    spacing: mp.px(24)
    interactive: false
    boundsBehavior: Flickable.StopAtBounds
    cacheBuffer: height
    onCountChanged: if (count > 0) Qt.callLater(function () { fsLyr.follow(true); })
    onHeightChanged: Qt.callLater(function () { fsLyr.follow(true); })
    onWidthChanged: Qt.callLater(function () { fsLyr.follow(true); })
    readonly property real lineW: Math.min(width - mp.px(120), mp.px(1500))
    readonly property real curScale: 1.12
    property real fVel: 0
    property real fPos: 0
    property bool fOn: false
    function fTarget() {
        var c = mp.lyrIndex, it = itemAtIndex(c);
        if (!it) return NaN;
        var y = it.y;
        for (var j = Math.max(0, c - 4); j < c; j++) { var a = itemAtIndex(j); if (a) y += a.finalH - a.height; }
        var tgt = y + it.finalH / 2 - height / 2;
        return Math.max(originY, Math.min(originY + Math.max(0, contentHeight - height), tgt));
    }
    function follow(instant) {
        if (!mp.lyrFull || !mp.lyr.synced || mp.lyrIndex < 0 || lyrFs.fsWheel.recent || height <= 0) { fOn = false; return; }
        var it = itemAtIndex(mp.lyrIndex);
        if (!it) { positionViewAtIndex(mp.lyrIndex, ListView.Center); it = itemAtIndex(mp.lyrIndex); if (!it) return; }
        var tgt = fTarget();
        if (instant || Math.abs(tgt - contentY) > height * 1.5) { contentY = tgt; fVel = 0; }
        if (!fOn) fPos = contentY;
        fOn = true;
    }
    FrameAnimation {
        running: fsLyr.fOn && lyrFs.visible && mp.visible
        onTriggered: {
            if (lyrFs.fsWheel.recent) { fsLyr.fOn = false; fsLyr.fVel = 0; return; }
            var tgt = fsLyr.fTarget();
            if (isNaN(tgt)) return;
            if (Math.abs(fsLyr.contentY - fsLyr.fPos) > 2) fsLyr.fPos = fsLyr.contentY;
            var r = mp.springStep(fsLyr.fPos - tgt, fsLyr.fVel, 10, Math.min(frameTime, 1 / 30));
            if (Math.abs(r[0]) < 0.3 && Math.abs(r[1]) < 6) { fsLyr.fPos = tgt; fsLyr.contentY = tgt; fsLyr.fVel = 0; fsLyr.fOn = false; return; }
            fsLyr.fPos = tgt + r[0]; fsLyr.contentY = fsLyr.fPos; fsLyr.fVel = r[1];
        }
    }
    onContentHeightChanged: if (mp.lyrFull && mp.lyr.synced && !lyrFs.fsWheel.recent) fOn = true
    Connections {
        target: mp
        function onLyrIndexChanged() { fsLyr.follow(false); }
        function onLyrChanged() { Qt.callLater(function () { fsLyr.positionViewAtBeginning(); fsLyr.follow(true); }); }
    }
    Connections {
        target: lyrFs.fsWheel
        function onRecentChanged() { if (lyrFs.fsWheel.recent) { fsLyr.fOn = false; fsLyr.fVel = 0; } else fsLyr.follow(false); }
    }
    // half-window padding so the first/last lines can center
    header: Item { width: 1; height: fsLyr.height * (mp.lyr.synced ? 0.5 : 0.18) }
    footer: Item { width: 1; height: fsLyr.height * 0.5 }
    delegate: Item {
        id: fsRow
        required property var modelData
        required property int index
        readonly property bool isCur: mp.lyr.synced && index === mp.lyrIndex
        readonly property int dist: mp.lyr.synced && mp.lyrIndex >= 0 ? Math.abs(index - mp.lyrIndex) : 0
        property real glow: isCur ? 1 : 0
        Behavior on glow { NumberAnimation { duration: mp.lyrMotionMs + 60; easing.type: Easing.OutCubic } }
        width: fsLyr.width
        height: fsWrap.height
        readonly property real finalH: fsLine.height + (subText !== "" ? fsSub.implicitHeight + mp.px(10) : 0)
        readonly property string subText: (fsRow.isCur || !mp.lyr.synced) ? mp.lyrSubAt(fsRow.index) : ""
        property string subShown: ""
        onSubTextChanged: if (subText !== "") subShown = subText
        property real subVis: subText !== "" ? 1 : 0
        Behavior on subVis { NumberAnimation { duration: mp.lyrMotionMs + 60; easing.type: Easing.OutCubic } }
        Item {
            id: fsWrap
            width: fsLine.width
            height: fsLine.height + (fsSub.implicitHeight + mp.px(10)) * fsRow.subVis
            x: Math.round((fsRow.width - width) / 2)
            transformOrigin: Item.Center
            scale: fsRow.isCur ? fsLyr.curScale : 1
            Behavior on scale { NumberAnimation { duration: mp.lyrMotionMs + 60; easing.type: Easing.OutCubic } }
            opacity: !mp.lyr.synced ? 0.92 : fsRow.isCur ? 1 : Math.max(0.22, 0.62 - fsRow.dist * 0.08)
            Behavior on opacity { NumberAnimation { duration: mp.lyrMotionMs + 60; easing.type: Easing.OutCubic } }
            MultiEffect {
                source: fsLine
                anchors.fill: fsLine
                visible: fsRow.glow > 0.01
                blurEnabled: true
                blurMax: 32
                blur: 0.9
                colorization: 1.0
                colorizationColor: mp.cPrimary
                brightness: 0.1
                opacity: 0.42 * fsRow.glow
            }
            Text {
                id: fsLine
                width: Math.round(mp.lyr.synced ? fsLyr.lineW / fsLyr.curScale : fsLyr.lineW)
                text: fsRow.modelData.s === "" ? (mp.lyr.synced ? "♪" : " ") : mp.lyrShown(fsRow.index, fsRow.modelData.s)
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                font.family: mp.fontA
                font.pixelSize: mp.lyr.synced ? mp.px(56) : mp.px(38)
                font.weight: mp.lyr.synced ? Font.Bold : Font.DemiBold
                lineHeight: 1.1
                color: !mp.lyr.synced ? mp.cOnSurface : fsRow.isCur ? lyrFs.activeCol : mp.cOnSurfVar
                Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : mp.lyrMotionMs + 60; easing.type: Easing.OutCubic } }
                HoverHandler { enabled: mp.lyr.synced; cursorShape: Qt.PointingHandCursor }
                TapHandler { enabled: mp.lyr.synced; onTapped: { mp.seekTo(fsRow.modelData.t); if (!mp.playing) mp.togglePlay(); lyrFs.fsWheel.recent = false; } }
            }
            Text {
                id: fsSub
                y: fsLine.height + mp.px(10)
                width: fsLine.width
                visible: fsRow.subVis > 0.01
                opacity: fsRow.subVis * 0.82
                text: fsRow.subShown
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                font.family: mp.fontB
                font.pixelSize: mp.lyr.synced ? mp.px(26) : mp.px(21)
                font.italic: true
                color: mp.cOnSurfVar
            }
        }
    }
}
