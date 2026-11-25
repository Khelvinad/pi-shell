import QtQuick
import "../ui" as RcUi

Item {
    id: lower
    property alias lti: lti
    property alias lineText: lineText
    required property var ls
    anchors.top: ls.hint.bottom; anchors.topMargin: ls.px(8)
    anchors.bottom: ls.foot.top; anchors.bottomMargin: ls.px(6)
    x: ls.px(14); width: parent.width - ls.px(28)

    Rectangle {
        id: preview
        width: Math.round(parent.width * 0.42) - ls.px(5); height: parent.height
        radius: ls.rc(ls.px(18))
        color: ls.cField
        clip: true
        readonly property int ci: {
            var F = ls.flat, t = ls.playT, a = -1;
            for (var i = 0; i < F.length; i++) { if (F[i].t <= t) a = i; else break; }
            return a;
        }
        readonly property bool gap: ci >= 0 && ls.flat[ci] && ls.playT >= ls.flat[ci].e
        Column {
            anchors.centerIn: parent
            width: parent.width - ls.px(32)
            spacing: ls.px(6)
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; RcUi.Marquee {}
                text: preview.ci >= 1 && !preview.gap ? ls.flat[preview.ci - 1].s : (preview.ci >= 0 && preview.gap ? ls.flat[preview.ci].s : "")
                font.family: ls.fB; font.pixelSize: ls.px(12); color: ls.ga(ls.cVar, 0.5)
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; RcUi.Marquee {}
                text: preview.ci >= 0 && !preview.gap ? ls.flat[preview.ci].s : "♪"
                font.family: ls.fA; font.pixelSize: ls.px(20); font.weight: Font.Bold
                color: ls.cPri
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; RcUi.Marquee {}
                text: preview.ci + 1 < ls.flat.length ? ls.flat[preview.ci + 1].s : ""
                font.family: ls.fB; font.pixelSize: ls.px(12); color: ls.ga(ls.cVar, 0.7)
            }
        }
        Text {
            x: ls.px(14); y: ls.px(10)
            text: ls.tx("Vista previa", "Preview")
            font.family: ls.fB; font.pixelSize: ls.px(10); font.weight: Font.DemiBold
            color: ls.cMuted
        }
    }

    Rectangle {
        id: insp
        x: preview.width + ls.px(10); width: parent.width - x; height: parent.height
        radius: ls.rc(ls.px(18))
        color: ls.cField
        readonly property var fl: { var _ = ls.focRev + ls.ver; return ls.focusLine(); }
        Column {
            x: ls.px(14); y: ls.px(10)
            width: parent.width - ls.px(28)
            spacing: ls.px(8)
            visible: !!insp.fl
            Row {
                width: parent.width
                spacing: ls.px(6)
                Text {
                    id: inspTitle
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - ls.px(70)
                    elide: Text.ElideRight; RcUi.Marquee {}
                    text: {
                        var f = insp.fl; if (!f) return "";
                        var n = 0; for (var i = 0; i < f.bi; i++) n += ls.blocks[i].lines.length;
                        return ls.tx("Línea ", "Line ") + (n + f.k + 1) + ls.tx(" de ", " of ") + ls.lineCount + "  ·  " + ls.tx("bloque ", "block ") + (f.bi + 1)
                               + (!ls.segOnAt(f.l.t) ? "  ·  " + ls.tx("en una parte quitada", "in a removed part") : "");
                    }
                    font.family: ls.fB; font.pixelSize: ls.px(10.5); font.weight: Font.DemiBold
                    color: insp.fl && !ls.segOnAt(insp.fl.l.t) ? ls.cErr : ls.cMuted
                }
                Btn { small: true; glyph: "keyboard_arrow_up"; tip: ls.tx("Línea anterior (↑)", "Previous line (↑)"); onClicked: ls.stepFocus(-1) }
                Btn { small: true; glyph: "keyboard_arrow_down"; tip: ls.tx("Línea siguiente (↓)", "Next line (↓)"); onClicked: ls.stepFocus(1) }
            }
            Rectangle {
                id: lineText
                property alias input: lti
                width: parent.width; height: ls.px(34)
                radius: ls.rc(height / 2)
                color: ls.ga(ls.cVar, 0.08)
                border.width: lti.activeFocus ? 1 : 0
                border.color: ls.ga(ls.cPri, 0.6)
                TextInput {
                    id: lti
                    anchors.left: parent.left; anchors.leftMargin: ls.px(14)
                    anchors.right: parent.right; anchors.rightMargin: ls.px(14)
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    color: ls.cText
                    font.family: ls.fB; font.pixelSize: ls.px(13)
                    selectByMouse: true
                    selectionColor: ls.ga(ls.cPri, 0.45)
                    selectedTextColor: ls.cText
                    property bool loading: false
                    onTextEdited: if (!loading) ls.setLineText(text)
                    onAccepted: { ls.forceActiveFocus(); }
                    Keys.onEscapePressed: (e) => { ls.forceActiveFocus(); e.accepted = true; }
                    Keys.onUpPressed: (e) => { ls.stepFocus(-1); e.accepted = true; }
                    Keys.onDownPressed: (e) => { ls.stepFocus(1); e.accepted = true; }
                    function reload() { var f = ls.focusLine(); loading = true; text = f ? f.l.s : ""; loading = false; }
                    Connections { target: ls; function onFocRevChanged() { lti.reload(); } function onBlocksChanged() { if (!lti.activeFocus) lti.reload(); } }
                }
            }
            Item {
              width: parent.width; height: ls.px(30)
              Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: ls.px(4)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: ls.tx("Inicio", "Start")
                    font.family: ls.fB; font.pixelSize: ls.px(11); color: ls.cMuted
                }
                Btn { small: true; glyph: "remove"; tip: ls.tx("−50 ms (solo esta línea)", "−50 ms (this line only)"); onClicked: { var f = insp.fl; if (f) ls.setLineTime(f.b.id, f.k, f.l.t - 0.05, false); } }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: ls.px(64); horizontalAlignment: Text.AlignHCenter
                    text: insp.fl ? ls.fmtT(insp.fl.l.t) : ""
                    font.family: ls.fB; font.pixelSize: ls.px(13); font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                    color: ls.cText
                }
                Btn { small: true; glyph: "add"; tip: ls.tx("+50 ms (solo esta línea)", "+50 ms (this line only)"); onClicked: { var f = insp.fl; if (f) ls.setLineTime(f.b.id, f.k, f.l.t + 0.05, false); } }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: ls.px(6)
                    text: insp.fl ? "· " + (ls.lineEnd(insp.fl.b, insp.fl.k) - insp.fl.l.t).toFixed(2) + " s" : ""
                    font.family: ls.fB; font.pixelSize: ls.px(11); color: ls.cMuted
                }
              }
              Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: ls.px(2)
                Pill {
                    anchors.verticalCenter: parent.verticalCenter
                    small: true; glyph: "my_location"; label: ls.tx("Marcar (T)", "Stamp (T)"); primary: true
                    tip: ls.tx("Esta línea empieza donde está el cursor y todo lo que sigue se mueve con ella", "This line starts at the playhead and everything after follows")
                    onClicked: ls.markHere(true)
                }
                Item { width: ls.px(4); height: 1 }
                Btn { small: true; glyph: "play_arrow"; tip: ls.tx("Escuchar desde un segundo antes", "Listen from one second before"); onClicked: { if (insp.fl) { ls.seek(Math.max(0, insp.fl.l.t - 1)); if (!ls.playing) ls.togglePlay(); } } }
                Btn { small: true; glyph: "call_split"; tip: ls.tx("Partir el texto en dos donde está el cursor del texto", "Split the text in two at the text cursor"); onClicked: ls.splitLineText(lti.cursorPosition) }
                Btn { small: true; glyph: "delete"; danger: true; tip: ls.tx("Borrar esta línea (Mayús+Supr)", "Delete this line (Shift+Del)"); onClicked: ls.deleteFocusLine() }
              }
            }
        }
        Text {
            anchors.centerIn: parent
            width: parent.width - ls.px(40)
            visible: !insp.fl
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: ls.tx("Haz clic en una línea de la pista de letra para editar su texto y su tiempo",
                        "Click a line in the lyrics track to edit its text and timing")
            font.family: ls.fB; font.pixelSize: ls.px(12); color: ls.cMuted
        }
    }
}
