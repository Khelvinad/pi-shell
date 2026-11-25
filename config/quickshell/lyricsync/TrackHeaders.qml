import QtQuick
import "../appkit"
import "../ui" as RcUi

Item {
    id: hdrs
    required property var ls
    x: 0; y: ls.rulerH
    width: ls.hdrW; height: ls.trackH * 2 + ls.px(8)

    Item {
        width: parent.width; height: ls.trackH
        Column {
            x: ls.px(14); width: parent.width - ls.px(22)
            anchors.verticalCenter: parent.verticalCenter
            spacing: ls.px(3)
            Row {
                spacing: ls.px(6)
                Glyph { text: "graphic_eq"; size: ls.px(17); color: ls.cPri; anchors.verticalCenter: parent.verticalCenter }
                Text { text: ls.tx("Audio", "Audio"); font.family: ls.fA; font.pixelSize: ls.px(13); font.weight: Font.DemiBold; color: ls.cText; anchors.verticalCenter: parent.verticalCenter }
            }
            Text {
                width: parent.width; elide: Text.ElideRight; RcUi.Marquee {}
                text: !ls.info ? "" : [ls.info.format, ls.info.bitrate ? ls.info.bitrate + " kbps" : "", ls.fmtT(ls.dur, false)].filter(Boolean).join(" · ")
                font.family: ls.fB; font.pixelSize: ls.px(10.5); color: ls.cMuted
            }
            Text {
                width: parent.width; elide: Text.ElideRight; RcUi.Marquee {}
                visible: ls.audioCut
                text: "✂ " + ls.fmtT(ls.keptDur, false) + "  (−" + (ls.dur - ls.keptDur).toFixed(1) + " s)"
                font.family: ls.fB; font.pixelSize: ls.px(10.5); font.weight: Font.DemiBold; color: ls.cTer
            }
            Pill {
                visible: ls.audioCut || ls.segs.length > 1
                small: true; glyph: "restart_alt"; label: ls.tx("Restaurar", "Restore")
                tip: ls.tx("Deshacer todos los cortes del audio", "Undo all audio cuts")
                onClicked: ls.restoreAudio()
            }
        }
    }
    Rectangle { y: ls.trackH + ls.px(3); x: ls.px(10); width: parent.width - ls.px(20); height: 1; color: ls.cLine }
    Item {
        y: ls.trackH + ls.px(8)
        width: parent.width; height: ls.trackH
        Column {
            x: ls.px(14); width: parent.width - ls.px(22)
            anchors.verticalCenter: parent.verticalCenter
            spacing: ls.px(4)
            Row {
                spacing: ls.px(6)
                Glyph { text: "lyrics"; size: ls.px(17); color: ls.cPri; anchors.verticalCenter: parent.verticalCenter }
                Text { text: ls.tx("Letra", "Lyrics"); font.family: ls.fA; font.pixelSize: ls.px(13); font.weight: Font.DemiBold; color: ls.cText; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: ls.lineCount + " · " + ls.blocks.length + " " + ls.tx("bloq.", "blk.")
                    font.family: ls.fB; font.pixelSize: ls.px(10); color: ls.cMuted
                }
            }
            Rectangle {
                id: grip
                width: parent.width; height: ls.px(30)
                radius: ls.rc(height / 2)
                visible: ls.blocks.length > 0
                color: gripMa.pressed ? ls.cPri : ls.ga(ls.cPri, gripMa.containsMouse ? 0.26 : 0.15)
                border.width: 1; border.color: ls.ga(ls.cPri, 0.4)
                Behavior on color { ColorAnimation { duration: ls.mp.themeSwitching ? 0 : 140 } }
                Row {
                    anchors.centerIn: parent
                    spacing: ls.px(5)
                    Glyph { text: "swap_horiz"; size: ls.px(17); color: gripMa.pressed ? ls.cOnPri : ls.cPri; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: gripMa.pressed || Math.abs(ls.shownOffset) > 0.004 ? ls.fmtOff(ls.shownOffset) : ls.tx("Mover todo", "Move all")
                        font.family: ls.fB; font.pixelSize: ls.px(11.5); font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                        color: gripMa.pressed ? ls.cOnPri : ls.cPri
                    }
                }
                MouseArea {
                    id: gripMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.SizeHorCursor
                    preventStealing: true
                    onContainsMouseChanged: { if (containsMouse) ls.mp.showTip(ls.tx("Arrastra a los lados para mover toda la letra a la vez", "Drag sideways to move all the lyrics at once"), grip); else ls.mp.hideTip(grip); }
                    onPressed: (m) => {
                        ls.forceActiveFocus(); ls.mp.hideTip(grip);
                        var all = ls.allSet();
                        var prev = Object.assign({}, ls.sel);
                        ls.selectAll();
                        ls.dragSt = { kind: "move", set: all, grab: ls.blocks[0].id, i: 0, x0: m.x, base: ls.clone(ls.blocks), before: ls.stateStr(), moved: false, grip: true, all: true, prevSel: prev };
                    }
                    onPositionChanged: (m) => { if (pressed) ls.lyrMove({ x: m.x, modifiers: m.modifiers }); }
                    onReleased: { ls.lyrRelease(); }
                }
            }
            Row {
                spacing: ls.px(3)
                visible: ls.blocks.length > 0
                Repeater {
                    model: [-0.5, -0.1, 0.1, 0.5]
                    delegate: Rectangle {
                        required property var modelData
                        width: (grip.width - ls.px(9)) / 4; height: ls.px(22); radius: ls.rc(ls.px(11))
                        color: nudHov.hovered ? ls.ga(ls.cVar, 0.18) : ls.ga(ls.cVar, 0.09)
                        Text {
                            anchors.centerIn: parent
                            text: (modelData > 0 ? "+" : "−") + Math.abs(modelData)
                            font.family: ls.fB; font.pixelSize: ls.px(10.5); font.weight: Font.DemiBold
                            color: ls.cVar
                        }
                        HoverHandler { id: nudHov; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: ls.nudge(modelData, true) }
                    }
                }
            }
        }
    }
}
