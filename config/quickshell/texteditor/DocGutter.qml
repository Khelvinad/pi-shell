pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    id: gutter
    required property var ed
    required property var doc
    anchors.left: parent.left
    anchors.top: doc.banner.bottom
    anchors.bottom: parent.bottom
    readonly property int digits: Math.max(3, String(doc.lineTotal).length)
    width: Math.round(ed.charW * digits + ed.px(30))
    color: ed.bgGutter
    clip: true
    Repeater {
        model: doc.gutterRows
        delegate: Item {
            id: gr
            required property var modelData
            readonly property int ln: modelData.n - 1
            readonly property bool inSel: doc.selChars > 0 && ln >= doc.selLo && ln <= doc.selHi
            y: modelData.y
            width: gutter.width
            height: modelData.h
            Rectangle {
                anchors.fill: parent
                visible: gr.inSel
                color: ed.ga(ed.cPrimary, 0.14)
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: ed.px(14)
                height: ed.lineH
                verticalAlignment: Text.AlignVCenter
                text: gr.modelData.n
                font.family: ed.monoFont
                font.pixelSize: ed.codeSize * 0.9
                color: gr.ln === doc.curLine ? ed.cOnSurface : (gr.inSel ? ed.cPrimary : ed.ga(ed.cMuted, 0.8))
                font.weight: gr.ln === doc.curLine ? Font.DemiBold : Font.Normal
            }
        }
    }
    MouseArea {
        id: gutterMa
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        property int anchorLine: 0
        property real lastY: 0
        function lineAtY(y) {
            var yy = Math.max(0, Math.min(y, gutter.height - 1)) + doc.flick.contentY;
            return doc.lineOf(te.positionAt(te.leftPadding, yy));
        }
        onPressed: (m) => {
            doc.sync();
            var l = lineAtY(m.y);
            if (m.modifiers & Qt.ShiftModifier) {
                var anchorPos = te.cursorPosition === te.selectionEnd ? te.selectionStart : te.selectionEnd;
                anchorLine = doc.lineOf(anchorPos);
            } else anchorLine = l;
            lastY = m.y;
            doc.selectLines(anchorLine, l);
            te.forceActiveFocus();
        }
        onPositionChanged: (m) => {
            if (!pressed) return;
            lastY = m.y;
            doc.selectLines(anchorLine, lineAtY(m.y));
        }
        Timer {
            interval: 30
            repeat: true
            running: gutterMa.pressed && (gutterMa.lastY < 0 || gutterMa.lastY > gutter.height)
            onTriggered: {
                var dy = gutterMa.lastY < 0 ? gutterMa.lastY : gutterMa.lastY - gutter.height;
                var maxY = Math.max(0, doc.flick.contentHeight - doc.flick.height);
                doc.flick.contentY = Math.max(0, Math.min(maxY, doc.flick.contentY + dy * 0.6));
                doc.selectLines(gutterMa.anchorLine, gutterMa.lineAtY(gutterMa.lastY));
            }
        }
    }
}
