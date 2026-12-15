import QtQuick
import ".."
import "../ui"
import "../widgets"

// Media bulge card: gear-clipped cover hero, now column, tabs for lyrics/EQ/sound/visualizer
Rectangle {
    id: mx
    property bool vert: false
    property bool compact: false
    property bool open: false
    property int page: 0
    property int dir: 1
    property alias eqRep: eqPage.rep
    signal step(int dir)
    signal jump(int index)
    radius: m3.cPanel(14)
    color: globalState.alloyGlassEnabled ? ga(pal.alloySurface, globalState.alloyGlassOpacity) : pal.alloySurface
    border.width: 1
    border.color: ga(pal.alloyOutline, globalState.alloyOutlineStrength * 0.65)
    Behavior on color { M3ColorAnim {} }

    readonly property bool playing: globalState.mediaStatus === "Playing"
    readonly property bool hasMedia: globalState.mediaTitle !== ""
    readonly property real bass: {
        if (!playing) return 0;
        var b = globalState.cavaBars, m = 0;
        for (var i = 0; i < 4; i++) m = Math.max(m, b[i] || 0);
        return Math.min(1, m);
    }
    readonly property string playerLabel: {
        var n = mediaFollowProcess.playerName || "";
        if (n === "") return tr("mx_player");
        if (n.indexOf("qsmusic") === 0) return tr("mx_player");
        n = n.split(".")[0].replace(/[_-]+/g, " ");
        return n.charAt(0).toUpperCase() + n.slice(1);
    }
    readonly property var pages: [
        { icon: "lyrics", label: tr("lyrics_title") },
        { icon: "equalizer", label: tr("mx_pg_eq") },
        { icon: "volume_up", label: tr("mx_pg_sound") },
        { icon: "graphic_eq", label: tr("mx_pg_visual") }
    ]
    function fmt(s) { s = Math.max(0, Math.round(s || 0)); return Math.floor(s / 60) + ":" + (s % 60 < 10 ? "0" : "") + (s % 60); }

    function replay() {
        ringPop.snap(0.86); ringPop.target = 1;
        titleIn(1);
        var ps = [lyricsPage, eqPage, soundPage, visualPage];
        if (ps[page]) ps[page].replay();
    }
    function titleIn(d) { tSlide.snap(28 * d); tSlide.target = 0; tFade.snap(0); tFade.target = 1; }
    Connections {
        target: globalState
        function onMediaTitleChanged() { mx.titleIn(1); ringPop.snap(0.9); ringPop.target = 1; }
    }

    MouseArea {
        anchors.fill: parent
        enabled: !mx.compact
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property real acc: 0
        property double last: 0
        onClicked: (m) => mx.step(m.button === Qt.RightButton ? -1 : 1)
        onWheel: (w) => {
            acc += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
            var now = Date.now();
            if (Math.abs(acc) >= 120 && now - last > 200) { mx.step(acc < 0 ? 1 : -1); last = now; acc = 0; }
        }
    }

    readonly property real ringSize: compact ? (vert ? 120 : mx.height - 36)
                                     : vert ? Math.min(mx.width - 140, 210) : Math.min(mx.height - 36, 212)
    Item {
        id: ringBox
        width: mx.ringSize; height: width
        x: mx.vert ? (mx.width - width) / 2 : 16
        y: mx.vert ? 16 : (mx.height - height) / 2
        Spring { id: ringPop; token: "spatialDefault"; target: 1 }
        Spring { id: ringPress; token: "spatialFast"; target: ringMa.pressed ? 0.94 : 1 }
        Spring { id: ringBeat; token: "spatialFast"; target: 1 + 0.035 * mx.bass }
        scale: ringPop.value * ringPress.value * ringBeat.value

        MediaArtRing {
            anchors.fill: parent
            artUrl: globalState.mediaArtUrl
            pct: globalState.mediaPosition
            running: mx.open && mx.playing
            ringColor: m3.primary
            fallbackColor: m3.cardTile
            iconColor: m3.inkSurfaceVariant
        }
        // hover: play/pause disc in the middle of the cover
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.3; height: width
            radius: mx.playing ? m3.cCtl(width * 0.3) : width / 2
            Behavior on radius { M3SpringAnim { token: "spatialFast" } }
            color: m3.alpha(m3.primaryContainer, 0.88)
            opacity: ringMa.containsMouse ? 1 : 0
            scale: ringMa.containsMouse ? 1 : 0.6
            Behavior on opacity { M3NumberAnim { duration: m3.durFast } }
            Behavior on scale { M3SpringAnim { token: "spatialFast" } }
            EIcon {
                anchors.centerIn: parent
                name: mx.playing ? "pause" : "play_arrow"
                size: parent.width * 0.5
                color: m3.inkPrimaryContainer
            }
        }
        MouseArea {
            id: ringMa
            anchors.centerIn: parent
            width: parent.width * 0.8; height: width
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { globalState.mediaStatus = mx.playing ? "Paused" : "Playing"; audioPlayer.playPause(); ringPop.snap(0.9); ringPop.target = 1; }
            onWheel: (w) => w.accepted = false
        }
    }

    Item {
        id: nowBox
        x: mx.vert ? 18 : ringBox.x + ringBox.width + 20
        width: mx.vert ? mx.width - 36 : (mx.compact ? mx.width - x - 18 : 248)
        height: transport.y + transport.height
        y: mx.vert ? ringBox.y + ringBox.height + 14 : (mx.height - height) / 2

        Row {
            id: chips
            x: mx.vert ? Math.max(0, (nowBox.width - implicitWidth) / 2) : 0
            spacing: 6
            visible: !mx.compact
            height: visible ? 28 : 0
            Rectangle {
                id: playerChip
                height: 28
                width: Math.min(nowBox.width * 0.55, pRow.implicitWidth + 22)
                radius: 14
                color: m3.cardTile
                Row {
                    id: pRow
                    anchors.verticalCenter: parent.verticalCenter
                    x: 9
                    spacing: 5
                    EIcon { anchors.verticalCenter: parent.verticalCenter; name: "headphones"; size: 16; color: m3.primary }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, nowBox.width * 0.55 - 44)
                        text: mx.playerLabel
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                        color: m3.inkSurface
                        elide: Text.ElideRight
                    }
                }
            }
            Rectangle {
                height: 28
                width: Math.min(sRow.implicitWidth + 20, nowBox.width - playerChip.width - chips.spacing)
                clip: true
                radius: mx.playing ? m3.cCtl(10) : 14
                Behavior on radius { M3SpringAnim { token: "spatialFast" } }
                color: mx.playing ? m3.primaryContainer : "transparent"
                border.width: mx.playing ? 0 : 1
                border.color: m3.outlineVariant
                Behavior on color { M3ColorAnim {} }
                Row {
                    id: sRow
                    anchors.centerIn: parent
                    spacing: 6
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        height: 12
                        spacing: 2
                        Repeater {
                            model: 4
                            Rectangle {
                                required property int index
                                readonly property real v: mx.playing ? Math.min(1, globalState.cavaBars[[1, 5, 9, 13][index]] || 0) : 0.15
                                width: 3; radius: 1.5
                                height: Math.max(3, 12 * v)
                                y: (12 - height) / 2
                                color: mx.playing ? m3.inkPrimaryContainer : m3.inkSurfaceVariant
                                Behavior on height { M3SpringAnim { token: "spatialFast" } }
                            }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, nowBox.width - playerChip.width - chips.spacing - 44)
                        elide: Text.ElideRight
                        text: tr(mx.playing ? "mx_playing" : mx.hasMedia ? "mx_paused" : "mx_idle")
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                        color: mx.playing ? m3.inkPrimaryContainer : m3.inkSurfaceVariant
                    }
                }
            }
        }

        Spring { id: tSlide; token: "spatialDefault"; target: 0 }
        Spring { id: tFade; token: "effectsDefault"; target: 1 }
        // fixed clip box: the track-change slide must not poke into the pages column
        Item {
            id: titlesClip
            y: chips.height + (mx.compact ? 0 : 12)
            width: nowBox.width
            height: titles.height
            clip: true
        Column {
            id: titles
            width: nowBox.width
            spacing: 2
            opacity: tFade.value
            transform: Translate { x: tSlide.value }
            Text {
                width: parent.width
                horizontalAlignment: mx.vert ? Text.AlignHCenter : Text.AlignLeft
                text: mx.hasMedia ? globalState.mediaTitle : tr("no_media_playing")
                font.family: globalState.fontPrimary; font.pixelSize: Math.round((mx.compact ? 18 : 23) * globalState.fontScale); font.weight: Font.Bold
                color: m3.inkSurface
                elide: Text.ElideRight; Marquee {}
            }
            Text {
                width: parent.width
                horizontalAlignment: mx.vert ? Text.AlignHCenter : Text.AlignLeft
                visible: text !== ""
                text: globalState.mediaArtist
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(14 * globalState.fontScale); font.weight: Font.Medium
                color: m3.primary
                elide: Text.ElideRight; Marquee {}
            }
        }
        }

        Item {
            id: seek
            y: titlesClip.y + titlesClip.height + (mx.compact ? 8 : 14)
            width: nowBox.width
            height: 22
            EWavyLinear {
                anchors.fill: parent
                value: rightPanelContent.mediaPanel.animPct
                animateValue: false
                active: m3.primary
                track: m3.alpha(m3.inkSurface, 0.14)
                wavy: mx.playing
                showHandle: true
                handleH: seekMa.pressed ? 26 : 22
                thickness: m3.progressThickness; amplitude: 3; wavelength: 30
                running: mx.open
            }
            MouseArea {
                id: seekMa
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                function seekTo(mx_) { var p = Math.max(0, Math.min(mx_ / seek.width, 1)); rightPanelContent.mediaPanel.animPct = p; audioPlayer.seekAbsolute(p * globalState.mediaDurSeconds); }
                onPressed: (m) => seekTo(m.x - 4)
                onPositionChanged: (m) => { if (pressed) seekTo(m.x - 4) }
                onWheel: (w) => w.accepted = false
            }
        }
        Item {
            id: times
            y: seek.y + seek.height + 2
            width: nowBox.width
            height: posT.implicitHeight
            Text {
                id: posT
                text: mx.fmt(globalState.mediaPosSeconds)
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                color: m3.inkSurfaceVariant
            }
            Text {
                anchors.right: parent.right
                text: globalState.mediaDurSeconds > 0 ? "-" + mx.fmt(globalState.mediaDurSeconds - globalState.mediaPosSeconds) : "—"
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                color: m3.inkSurfaceVariant
            }
        }

        Row {
            id: transport
            y: times.y + times.height + (mx.compact ? 6 : 12)
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: mx.compact ? 6 : 8
            readonly property real h: mx.compact ? 42 : 50
            MxButton { width: transport.h - 4; height: width; anchors.verticalCenter: parent.verticalCenter; icon: "skip_previous"; nudge: -7; onActivated: { audioPlayer.previous(); mx.titleIn(-1); } }
            MxButton { visible: !mx.compact; width: 40; height: 40; anchors.verticalCenter: parent.verticalCenter; icon: "replay_5"; iconSize: 20; nudge: -4; onActivated: audioPlayer.seekBack() }
            MxButton {
                id: playBtn
                Spring { id: playW; token: "spatialDefault"; target: mx.playing ? (mx.compact ? 64 : 80) : transport.h + 6 }
                width: playW.value
                height: transport.h + 6
                anchors.verticalCenter: parent.verticalCenter
                primary: true
                baseRadius: mx.playing ? m3.cCtl(18) : height / 2
                pressRadius: m3.cCtl(10)
                icon: mx.playing ? "pause" : "play_arrow"
                iconSize: 28
                onActivated: { globalState.mediaStatus = mx.playing ? "Paused" : "Playing"; audioPlayer.playPause(); }
            }
            MxButton { visible: !mx.compact; width: 40; height: 40; anchors.verticalCenter: parent.verticalCenter; icon: "forward_5"; iconSize: 20; nudge: 4; onActivated: audioPlayer.seekForward() }
            MxButton { width: transport.h - 4; height: width; anchors.verticalCenter: parent.verticalCenter; icon: "skip_next"; nudge: 7; onActivated: { audioPlayer.next(); mx.titleIn(1); } }
        }
    }

    Item {
        id: pane
        visible: !mx.compact
        x: mx.vert ? 18 : nowBox.x + nowBox.width + 24
        y: mx.vert ? nowBox.y + nowBox.height + 16 : 18
        width: mx.width - x - 18
        height: mx.height - y - 18

        WxTabs {
            id: tabs
            width: pane.width
            height: 40
            model: mx.pages
            iconW: 40
            current: mx.page
            onPick: (i) => mx.jump(i)
        }
        Item {
            y: tabs.height + 12
            width: pane.width
            height: pane.height - y
            clip: true
            MxLyricsPage { id: lyricsPage; index: 0; current: mx.page; vert: mx.vert }
            MxEqPage     { id: eqPage;     index: 1; current: mx.page; vert: mx.vert }
            MxSoundPage  { id: soundPage;  index: 2; current: mx.page; vert: mx.vert }
            MxVisualPage { id: visualPage; index: 3; current: mx.page; vert: mx.vert }
        }
    }
}
