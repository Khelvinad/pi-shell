import QtQuick
import QtQuick.Layouts
import QtMultimedia
import "../appkit"

Rectangle {
    id: vidEditor
    property alias veVideo: veVideo
    required property var gal
    anchors.fill: parent
    visible: gal.vidEdit !== null
    z: 70
    color: gal.light ? "#202020" : "#0c0c0c"

    RowLayout {
        id: veTop
        x: gal.px(12); width: parent.width - gal.px(24)
        height: gal.px(64)
        spacing: gal.px(8)
        IconBtn { onDark: true; glyph: "close"; onClicked: gal.closeVideoEditor() }
        Text {
            Layout.fillWidth: true
            text: gal.tx("Editar vídeo", "Edit video")
            font.family: gal.fontA; font.pixelSize: gal.px(17); font.weight: Font.Bold
            color: "white"
        }
        PillBtn {
            glyph: "save"; label: gal.tx("Guardar", "Save"); primary: true
            enabled: !gal.veBusy && gal.veEnd > gal.veStart
            onClicked: gal.saveMenu = !gal.saveMenu
        }
    }

    Item {
        id: veArea
        anchors.top: veTop.bottom
        anchors.bottom: veBottom.top
        anchors.left: parent.left; anchors.right: parent.right
        anchors.margins: gal.px(20)
        VideoOutput {
            id: veVideo
            anchors.fill: parent
            fillMode: VideoOutput.PreserveAspectFit
        }
        MouseArea {
            anchors.fill: parent
            enabled: !gal.veCropOn
            onClicked: { if (gal.vePlayer.playbackState === MediaPlayer.PlayingState) gal.vePlayer.pause(); else { if (gal.vePlayer.position / 1000 < gal.veStart || gal.vePlayer.position / 1000 >= gal.veEnd - 0.05) gal.vePlayer.setPosition(Math.round(gal.veStart * 1000)); gal.vePlayer.play(); } }
        }
        CropBox {
            anchors.fill: parent
            visible: gal.veCropOn && gal.veW > 0 && veVideo.contentRect.width > 0
            active: true
            vx: veVideo.contentRect.x; vy: veVideo.contentRect.y
            vw: veVideo.contentRect.width; vh: veVideo.contentRect.height
            srcW: gal.veW; srcH: gal.veH
            rect: gal.veCrop
            ratio: gal.veRatio
            onEdited: (r) => gal.veCrop = r
        }
    }

    Column {
        id: veBottom
        anchors.bottom: parent.bottom
        anchors.bottomMargin: gal.px(14)
        x: gal.px(24); width: parent.width - gal.px(48)
        spacing: gal.px(10)

        Item {
            id: veTimeline
            width: parent.width
            height: gal.px(56)
            readonly property real tw: width - gal.px(24)
            function tToX(t) { return gal.px(12) + (gal.veDur > 0 ? t / gal.veDur : 0) * tw; }
            function xToT(x) { return Math.max(0, Math.min(gal.veDur, (x - gal.px(12)) / tw * gal.veDur)); }
            Rectangle {
                x: gal.px(12); y: gal.px(18); width: veTimeline.tw; height: gal.px(20); radius: gal.rc(gal.px(6))
                color: Qt.rgba(1, 1, 1, 0.12)
            }
            Rectangle {
                x: veTimeline.tToX(gal.veStart); y: gal.px(18)
                width: Math.max(2, veTimeline.tToX(gal.veEnd) - x); height: gal.px(20)
                color: gal.ga(gal.cPrimary, 0.35)
                border.width: 2; border.color: gal.cPrimary
                radius: gal.rc(gal.px(6))
            }
            Rectangle {
                x: veTimeline.tToX(gal.vePlayer.position / 1000) - 1; y: gal.px(12)
                width: 2; height: gal.px(32); color: "white"
            }
            MouseArea {
                x: gal.px(12); y: gal.px(14); width: veTimeline.tw; height: gal.px(28)
                onPressed: (m) => gal.vePlayer.setPosition(Math.round(veTimeline.xToT(m.x + gal.px(12)) * 1000))
                onPositionChanged: (m) => { if (pressed) gal.vePlayer.setPosition(Math.round(veTimeline.xToT(m.x + gal.px(12)) * 1000)); }
            }
            Repeater {
                model: ["start", "end"]
                delegate: Item {
                    id: vh
                    required property string modelData
                    readonly property bool isStart: modelData === "start"
                    width: gal.px(24); height: gal.px(48)
                    x: veTimeline.tToX(isStart ? gal.veStart : gal.veEnd) - width / 2
                    y: gal.px(4)
                    Rectangle {
                        anchors.centerIn: parent
                        width: gal.px(12); height: gal.px(36); radius: gal.rc(gal.px(6))
                        color: gal.cPrimary
                        Rectangle { anchors.centerIn: parent; width: 2; height: gal.px(14); radius: gal.rc(1); color: gal.cOnPrimary }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.SizeHorCursor
                        onPositionChanged: (m) => {
                            if (!pressed) return;
                            var g = mapToItem(veTimeline, m.x, m.y);
                            var t = veTimeline.xToT(g.x);
                            if (vh.isStart) gal.veStart = Math.min(t, gal.veEnd - 0.2);
                            else gal.veEnd = Math.max(t, gal.veStart + 0.2);
                            gal.vePlayer.setPosition(Math.round((vh.isStart ? gal.veStart : gal.veEnd) * 1000));
                        }
                    }
                }
            }
        }

        RowLayout {
            width: parent.width
            spacing: gal.px(10)
            IconBtn {
                onDark: true; gsize: 26
                glyph: gal.vePlayer.playbackState === MediaPlayer.PlayingState ? "pause" : "play_arrow"
                onClicked: {
                    if (gal.vePlayer.playbackState === MediaPlayer.PlayingState) { gal.vePlayer.pause(); return; }
                    if (gal.vePlayer.position / 1000 < gal.veStart || gal.vePlayer.position / 1000 >= gal.veEnd - 0.05) gal.vePlayer.setPosition(Math.round(gal.veStart * 1000));
                    gal.vePlayer.play();
                }
            }
            Text {
                text: gal.fmtDur(gal.veStart) + " – " + gal.fmtDur(gal.veEnd) + "   (" + gal.fmtDur(gal.veEnd - gal.veStart) + ")"
                font.family: gal.fontB; font.pixelSize: gal.px(13); color: "white"
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredHeight: gal.px(40)
                Layout.preferredWidth: vcRow.width + gal.px(28)
                radius: gal.rc(height / 2)
                color: gal.veCropOn ? gal.cPrimary : (vcHov.hovered ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.08))
                Row {
                    id: vcRow
                    anchors.centerIn: parent
                    spacing: gal.px(8)
                    Glyph { anchors.verticalCenter: parent.verticalCenter; text: "crop"; size: gal.px(20); color: gal.veCropOn ? gal.cOnPrimary : "white" }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: gal.tx("Recortar tamaño", "Crop size"); font.family: gal.fontB; font.pixelSize: gal.px(13); font.weight: Font.DemiBold; color: gal.veCropOn ? gal.cOnPrimary : "white" }
                }
                HoverHandler { id: vcHov; cursorShape: Qt.PointingHandCursor }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        gal.veCropOn = !gal.veCropOn;
                        if (gal.veCropOn && gal.veW > 0 && gal.veCrop.w <= 1) gal.veCrop = ({ x: 0, y: 0, w: gal.veW, h: gal.veH });
                    }
                }
            }
            Repeater {
                model: gal.veCropOn ? gal.ratios : []
                delegate: Rectangle {
                    id: vrb
                    required property var modelData
                    readonly property bool sel: Math.abs(gal.veRatio - modelData.v) < 0.001
                    Layout.preferredHeight: gal.px(34)
                    Layout.preferredWidth: vrbT.implicitWidth + gal.px(22)
                    radius: gal.rc(height / 2)
                    color: sel ? gal.ga(gal.cPrimary, 0.35) : (vrbHov.hovered ? Qt.rgba(1, 1, 1, 0.12) : "transparent")
                    Text { id: vrbT; anchors.centerIn: parent; text: vrb.modelData.label; font.family: gal.fontB; font.pixelSize: gal.px(12); font.weight: Font.DemiBold; color: "white" }
                    HoverHandler { id: vrbHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea { anchors.fill: parent; onClicked: { gal.veRatio = vrb.modelData.v; gal.veCrop = gal.ratioRect(gal.veW, gal.veH, vrb.modelData.v); } }
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: gal.veBusy
        color: Qt.rgba(0, 0, 0, 0.6)
        MouseArea { anchors.fill: parent }
        Column {
            anchors.centerIn: parent
            spacing: gal.px(14)
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: gal.tx("Procesando vídeo…", "Processing video…") + "  " + Math.round(gal.veProgress * 100) + "%"; font.family: gal.fontB; font.pixelSize: gal.px(15); color: "white" }
            Rectangle {
                width: gal.px(320); height: gal.px(6); radius: gal.rc(3)
                color: Qt.rgba(1, 1, 1, 0.2)
                Rectangle { width: parent.width * gal.veProgress; height: parent.height; radius: gal.rc(3); color: gal.cPrimary }
            }
            PillBtn { anchors.horizontalCenter: parent.horizontalCenter; label: gal.tx("Cancelar", "Cancel"); onClicked: { if (gal.veJob) gal.call("cancel", { job: gal.veJob }); } }
        }
    }
}
