import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Item {
    required property var mp
    required property var playerPage
    anchors.fill: parent
    visible: mp.panelTab === "lyrics"
    ListView {
        RcUi.RoundClip { target: lyrList }
        id: lyrList
        anchors.fill: parent
        visible: mp.lyr.lines.length > 0
        model: mp.lyr.lines
        clip: true
        spacing: mp.px(6)
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: height * 2
        property real fVel: 0
        property real fPos: 0
        property bool fOn: false
        // Uses the rows' final heights so a collapsing subtitle can't pull the target back
        function fTarget() {
            var c = mp.lyrIndex, it = itemAtIndex(c);
            if (!it) return NaN;
            var y = it.y;
            for (var j = Math.max(0, c - 4); j < c; j++) { var a = itemAtIndex(j); if (a) y += a.finalH - a.height; }
            var tgt = y + it.finalH / 2 - height * 0.36;
            return Math.max(originY, Math.min(originY + Math.max(0, contentHeight - height), tgt));
        }
        function follow(instant) {
            if (!mp.lyr.synced || mp.lyrIndex < 0 || lyrWheel.recent || !visible || height <= 0) { fOn = false; return; }
            var it = itemAtIndex(mp.lyrIndex);
            if (!it) { positionViewAtIndex(mp.lyrIndex, ListView.Contain); it = itemAtIndex(mp.lyrIndex); if (!it) return; }
            var tgt = fTarget();
            if (instant || Math.abs(tgt - contentY) > height * 1.5) { contentY = tgt; fVel = 0; }
            if (!fOn) fPos = contentY;
            fOn = true;
        }
        FrameAnimation {
            running: lyrList.fOn && lyrList.visible && mp.visible
            onTriggered: {
                if (lyrWheel.recent) { lyrList.fOn = false; lyrList.fVel = 0; return; }
                var tgt = lyrList.fTarget();
                if (isNaN(tgt)) return;
                if (Math.abs(lyrList.contentY - lyrList.fPos) > 2) lyrList.fPos = lyrList.contentY;
                var r = mp.springStep(lyrList.fPos - tgt, lyrList.fVel, 11, Math.min(frameTime, 1 / 30));
                if (Math.abs(r[0]) < 0.3 && Math.abs(r[1]) < 6) { lyrList.fPos = tgt; lyrList.contentY = tgt; lyrList.fVel = 0; lyrList.fOn = false; return; }
                lyrList.fPos = tgt + r[0]; lyrList.contentY = lyrList.fPos; lyrList.fVel = r[1];
            }
        }
        onContentHeightChanged: if (mp.lyr.synced && !lyrWheel.recent) fOn = true
        Connections {
            target: mp
            function onLyrIndexChanged() { lyrList.follow(false); }
        }
        Connections {
            target: lyrWheel
            function onRecentChanged() { if (lyrWheel.recent) { lyrList.fOn = false; lyrList.fVel = 0; } else lyrList.follow(false); }
        }
        onVisibleChanged: if (visible) Qt.callLater(function () { lyrList.follow(true); })
        header: Item { width: 1; height: mp.px(36) }
        footer: Item { width: 1; height: lyrList.height * 0.5 }
        delegate: Text {
            id: lyrLine
            required property var modelData
            required property int index
            readonly property bool isCur: mp.lyr.synced && index === mp.lyrIndex
            readonly property bool past: mp.lyr.synced && index < mp.lyrIndex
            x: mp.px(12)
            width: mp.lyr.synced ? (lyrList.width - mp.px(24)) / 1.3 : lyrList.width - mp.px(24)
            transformOrigin: Item.Left
            scale: !mp.lyr.synced ? 1 : (isCur ? 1.3 : 1)
            opacity: 1
            Behavior on scale { NumberAnimation { duration: mp.lyrMotionMs; easing.type: Easing.OutCubic } }
            text: modelData.s === "" ? (mp.lyr.synced ? "♪" : " ") : mp.lyrShown(index, modelData.s)
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignLeft
            font.family: mp.fontA
            font.pixelSize: mp.lyr.synced ? mp.px(19) : mp.px(15.5)
            font.weight: mp.lyr.synced ? Font.Bold : Font.Normal
            lineHeight: 1.12
            color: !mp.lyr.synced ? mp.cOnSurfVar : isCur ? mp.cPrimary : past ? mp.ga(mp.cOnSurfVar, 0.45) : mp.ga(mp.cOnSurfVar, 0.75)
            Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : mp.lyrMotionMs; easing.type: Easing.OutCubic } }
            readonly property string subText: (isCur || !mp.lyr.synced) ? mp.lyrSubAt(index) : ""
            property string subShown: ""
            onSubTextChanged: if (subText !== "") subShown = subText
            property real subVis: subText !== "" ? 1 : 0
            Behavior on subVis { NumberAnimation { duration: mp.lyrMotionMs; easing.type: Easing.OutCubic } }
            bottomPadding: (lyrSub.implicitHeight + mp.px(3)) * subVis
            readonly property real finalH: implicitHeight - bottomPadding + (subText !== "" ? lyrSub.implicitHeight + mp.px(3) : 0)
            Text {
                id: lyrSub
                y: lyrLine.contentHeight + mp.px(3)
                width: lyrLine.width
                visible: lyrLine.subVis > 0.01
                opacity: lyrLine.subVis * 0.8
                text: lyrLine.subShown
                wrapMode: Text.WordWrap
                font.family: mp.fontB
                font.pixelSize: mp.lyr.synced ? mp.px(12) : mp.px(12.5)
                font.italic: true
                color: mp.cOnSurfVar
            }
            HoverHandler { id: lyrHov; enabled: mp.lyr.synced; cursorShape: Qt.PointingHandCursor }
            TapHandler { enabled: mp.lyr.synced; onTapped: { mp.seekTo(lyrLine.modelData.t); if (!mp.playing) mp.togglePlay(); } }
            Rectangle {
                z: -1
                anchors.fill: parent
                anchors.margins: -mp.px(6)
                radius: mp.rc(mp.px(10))
                color: mp.hovCol
                visible: lyrHov.hovered
            }
        }
        ScrollBar.vertical: AppScrollBar {}
    }
    WheelCatcher {
        id: lyrWheel
        flick: lyrList
        visible: lyrList.visible
        property bool recent: false
        onWheeled: { lyrWheel.recent = true; lyrRecent.restart(); }
        Timer { id: lyrRecent; interval: 4000; onTriggered: lyrWheel.recent = false }
    }
    IconBtn {
        id: lyrSyncBtn
        mp: playerPage.mp
        anchors.right: lyrTagBox.left
        anchors.rightMargin: mp.px(6)
        anchors.verticalCenter: lyrTagBox.verticalCenter
        visible: lyrList.visible
        implicitWidth: mp.px(30); implicitHeight: mp.px(30); radius: mp.rc(mp.px(15)); gsize: mp.px(19)
        glyph: "graphic_eq"
        tip: mp.tx("Ajustar la sincronización (Ctrl+Y)", "Adjust sync (Ctrl+Y)")
        onClicked: mp.openLyricSync(mp.curPath)
    }
    IconBtn {
        mp: playerPage.mp
        anchors.right: lyrSyncBtn.left
        anchors.rightMargin: mp.px(2)
        anchors.verticalCenter: lyrTagBox.verticalCenter
        visible: lyrList.visible
        implicitWidth: mp.px(30); implicitHeight: mp.px(30); radius: mp.rc(mp.px(15)); gsize: mp.px(19)
        glyph: "fullscreen"
        tip: mp.tx("Pantalla completa (F11)", "Full screen (F11)")
        onClicked: mp.setLyrFull(true)
    }
    Rectangle {
        id: lyrTagBox
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: mp.px(4)
        visible: lyrList.visible
        width: lyrTag.implicitWidth + mp.px(16)
        height: mp.px(22)
        radius: mp.rc(mp.px(11))
        color: mp.ga(mp.lyr.synced ? mp.cPrimary : mp.cOnSurfVar, 0.14)
        Text {
            id: lyrTag
            anchors.centerIn: parent
            text: mp.lyr.synced ? mp.tx("Sincronizada", "Synced") : mp.tx("Texto", "Plain")
            font.family: mp.fontB; font.pixelSize: mp.px(9.5); font.weight: Font.DemiBold
            color: mp.lyr.synced ? mp.cPrimary : mp.cOnSurfVar
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: if (mp.curPath) mp.openEditor([mp.curPath], "tags", "lyrics") }
    }
    Column {
        anchors.centerIn: parent
        width: parent.width - mp.px(32)
        visible: !lyrList.visible
        spacing: mp.px(10)
        Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: "lyrics"; size: mp.px(34); color: mp.cMutedDeep }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: mp.cur ? mp.tx("Esta canción no tiene letra", "This song has no lyrics") : mp.tx("La letra aparecerá aquí", "Lyrics will show here")
            font.family: mp.fontB; font.pixelSize: mp.px(14); color: mp.cMuted
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: mp.px(6)
            visible: !!mp.cur
            PillBtn {
                mp: playerPage.mp
                glyph: mp.npFetching ? "hourglass_top" : "travel_explore"
                label: mp.tx("Buscar en línea", "Find online")
                enabled: !mp.npFetching && mp.hasMutagen
                onClicked: mp.quickFetchLyrics()
            }
            PillBtn { mp: playerPage.mp; glyph: "edit"; label: mp.tx("Escribir", "Write"); onClicked: mp.openEditor([mp.curPath], "tags", "lyrics") }
        }
    }
}
