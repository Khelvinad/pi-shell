pragma ComponentBehavior: Bound
import QtQuick
import "../ui" as RcUi
import QtQuick.Controls

Flickable {
    RcUi.RoundClip { target: flick }
    id: flick
    property alias te: te
    required property var ed
    required property var doc
    anchors.left: doc.gutter.right
    anchors.right: parent.right
    anchors.top: doc.banner.bottom
    anchors.bottom: parent.bottom
    clip: true
    interactive: false
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: te.width
    contentHeight: te.height
    ScrollBar.vertical: TeScrollBar {}
    ScrollBar.horizontal: TeScrollBar {}
    onContentYChanged: Qt.callLater(doc.updateGutter)
    onHeightChanged: Qt.callLater(doc.updateGutter)
    onWidthChanged: Qt.callLater(doc.updateGutter)

    Item {
        width: te.width
        height: te.height
        Rectangle {
            visible: te.selectionStart === te.selectionEnd
            y: te.cursorRectangle.y
            width: parent.width
            height: te.cursorRectangle.height
            color: ed.ga(ed.cOnSurfVar, ed.light ? 0.07 : 0.055)
        }
        Repeater {
            model: doc.hlRows
            delegate: Rectangle {
                required property var modelData
                x: modelData.x - 1
                y: modelData.y
                width: modelData.w + 2
                height: modelData.h
                radius: ed.rc(3)
                color: modelData.cur ? ed.ga(ed.cPrimary, 0.42) : ed.ga(ed.cTertiary, 0.22)
                border.width: modelData.cur ? 1 : 0
                border.color: ed.cPrimary
            }
        }
    }

    TextEdit {
        id: te
        width: ed.wrap ? flick.width : Math.max(flick.width, implicitWidth)
        height: Math.max(implicitHeight + flick.height * 0.5, flick.height)
        leftPadding: ed.px(12)
        rightPadding: ed.px(28)
        topPadding: ed.px(6)
        bottomPadding: ed.px(6)
        textFormat: TextEdit.PlainText
        wrapMode: ed.wrap ? TextEdit.WrapAtWordBoundaryOrAnywhere : TextEdit.NoWrap
        font.family: ed.monoFont
        font.pixelSize: ed.codeSize
        color: ed.cOnSurface
        selectionColor: ed.ga(ed.cPrimary, 0.36)
        selectedTextColor: ed.cOnSurface
        selectByMouse: true
        persistentSelection: true
        tabStopDistance: ed.charW * ed.tabSize
        activeFocusOnPress: true
        focus: true
        cursorDelegate: Rectangle {
            width: Math.max(2, ed.px(2))
            radius: ed.rc(1)
            color: ed.cPrimary
            visible: te.activeFocus && doc.cursorOn
        }
        onTextChanged: doc.onEdited()
        onCursorPositionChanged: doc.cursorMoved()
        onSelectionStartChanged: doc.cursorMoved()
        onSelectionEndChanged: doc.cursorMoved()
        onCursorRectangleChanged: if (activeFocus) doc.ensureVisible(cursorRectangle)
        onContentHeightChanged: Qt.callLater(doc.updateGutter)
        onWidthChanged: Qt.callLater(doc.updateGutter)
        Keys.onPressed: (e) => doc.handleKey(e)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            cursorShape: Qt.IBeamCursor
            onPressed: (m) => {
                var p = te.positionAt(m.x, m.y);
                if (p < te.selectionStart || p > te.selectionEnd || te.selectionStart === te.selectionEnd) te.cursorPosition = p;
                te.forceActiveFocus();
                var g = mapToItem(ed.rootBg, m.x, m.y);
                ed.editMenu(doc, g.x, g.y);
            }
        }
    }
}
