pragma ComponentBehavior: Bound
import QtQuick
import "../ui" as RcUi
import QtQuick.Controls
import "../appkit"

Rectangle {
    id: searchPanel
    property alias resultsList: resultsList
    property alias findField: findField
    required property var ed
    visible: ed.showSearch
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    width: Math.min(ed.px(360), parent.width * 0.45)
    color: ed.bgGutter
    border.width: 1; border.color: ed.ga(ed.cMuted, ed.alloyLine * 0.45)
    Rectangle { width: 1; height: parent.height; color: ed.lineCol }

    Column {
        id: spTop
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 8
        Item {
            width: parent.width
            height: ed.px(28)
            Glyph { id: spIco; anchors.verticalCenter: parent.verticalCenter; text: "manage_search"; size: ed.px(18); color: ed.cPrimary }
            Text {
                anchors.left: spIco.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: ed.replaceMode ? ed.tx("Buscar y reemplazar", "Find and replace") : ed.tx("Buscar líneas", "Find lines")
                font.family: ed.fontA
                font.pixelSize: ed.px(14)
                font.weight: Font.DemiBold
                color: ed.cOnSurface
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                AppIconBtn {
                    width: ed.px(28); height: ed.px(28); gsize: ed.px(16)
                    glyph: "find_replace"
                    active: ed.replaceMode
                    tip: ed.tx("Reemplazar (Ctrl+H)", "Replace (Ctrl+H)")
                    onClicked: ed.replaceMode = !ed.replaceMode
                }
                AppIconBtn {
                    width: ed.px(28); height: ed.px(28); gsize: ed.px(16)
                    glyph: "close"
                    tip: ed.tx("Cerrar (Esc)", "Close (Esc)")
                    onClicked: ed.closeSearch()
                }
            }
        }
        AppField {
            id: findField
            width: parent.width
            height: ed.px(36)
            glyph: "search"
            placeholder: ed.tx("Buscar en el archivo…", "Find in file…")
            onEdited: (t) => { ed.findText = t; ed.searchSoon(true); }
            onAccepted: ed.findNext(1)
            onShiftAccepted: ed.findNext(-1)
            onEscaped: ed.closeSearch()
            onDownPressed: if (resultsList.count) { resultsList.currentIndex = Math.max(0, ed.cur ? ed.cur.matchIdx : 0); resultsList.forceActiveFocus(); }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                rightPadding: 8
                visible: ed.findText !== ""
                text: ed.findError !== "" ? "!" : !ed.cur || !ed.cur.matches.length ? "0" :
                      (ed.cur.matchIdx + 1) + "/" + (ed.cur.matches.length >= ed.maxMatches ? ed.maxMatches + "+" : ed.cur.matches.length)
                font.family: ed.fontB
                font.pixelSize: ed.px(11)
                color: ed.findError !== "" || (ed.cur && !ed.cur.matches.length) ? ed.cError : ed.cMuted
            }
        }
        AppField {
            id: replaceField
            visible: ed.replaceMode
            width: parent.width
            height: ed.px(36)
            glyph: "find_replace"
            placeholder: ed.findRegex ? ed.tx("Reemplazar ($1, $2…)", "Replace ($1, $2…)") : ed.tx("Reemplazar con…", "Replace with…")
            onEdited: (t) => ed.replaceText = t
            onAccepted: ed.replaceOne()
            onEscaped: ed.closeSearch()
        }
        Item {
            width: parent.width
            height: ed.px(30)
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                AppIconBtn { width: ed.px(30); height: ed.px(30); gsize: ed.px(17); glyph: "match_case"; active: ed.findCase; tip: ed.tx("Distinguir mayúsculas", "Match case"); onClicked: ed.findCase = !ed.findCase }
                AppIconBtn { width: ed.px(30); height: ed.px(30); gsize: ed.px(17); glyph: "match_word"; active: ed.findWord; tip: ed.tx("Palabra completa", "Whole word"); onClicked: ed.findWord = !ed.findWord }
                AppIconBtn { width: ed.px(30); height: ed.px(30); gsize: ed.px(17); glyph: "regular_expression"; active: ed.findRegex; tip: ed.tx("Expresión regular", "Regular expression"); onClicked: ed.findRegex = !ed.findRegex }
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                AppIconBtn { width: ed.px(30); height: ed.px(30); gsize: ed.px(18); glyph: "keyboard_arrow_up"; tip: ed.tx("Anterior (Shift+Enter)", "Previous (Shift+Enter)"); enabled: !!ed.cur && ed.cur.matches.length > 0; onClicked: ed.findNext(-1) }
                AppIconBtn { width: ed.px(30); height: ed.px(30); gsize: ed.px(18); glyph: "keyboard_arrow_down"; tip: ed.tx("Siguiente (Enter)", "Next (Enter)"); enabled: !!ed.cur && ed.cur.matches.length > 0; onClicked: ed.findNext(1) }
            }
        }
        Row {
            visible: ed.replaceMode
            spacing: 6
            AppPillBtn { glyph: "find_replace"; label: ed.tx("Reemplazar", "Replace"); enabled: !!ed.cur && ed.cur.matches.length > 0; onClicked: ed.replaceOne() }
            AppPillBtn { glyph: "done_all"; label: ed.tx("Reemplazar todo", "Replace all"); primary: true; enabled: !!ed.cur && ed.cur.matches.length > 0; onClicked: ed.replaceAll() }
        }
        Text {
            width: parent.width
            visible: ed.findText !== ""
            text: ed.findError !== "" ? ed.findError
                  : !ed.results.length ? ed.tx("Sin coincidencias", "No matches")
                  : (ed.resultLines === 1 ? ed.tx("%1 coincidencias en %2 línea", "%1 matches in %2 line") : ed.tx("%1 coincidencias en %2 líneas", "%1 matches in %2 lines"))
                          .arg(ed.fmtNum(ed.results.length) + (ed.results.length >= ed.maxMatches ? "+" : "")).arg(ed.fmtNum(ed.resultLines))
            font.family: ed.fontB
            font.pixelSize: ed.px(11)
            color: ed.findError !== "" ? ed.cError : ed.cMuted
            topPadding: 2
        }
    }

    ListView {
        RcUi.RoundClip { target: resultsList }
        id: resultsList
        anchors.top: spTop.bottom
        anchors.topMargin: 8
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        x: 6
        width: parent.width - 12
        clip: true
        model: ed.results
        boundsBehavior: Flickable.StopAtBounds
        interactive: false
        keyNavigationEnabled: true
        highlightFollowsCurrentItem: false
        ScrollBar.vertical: TeScrollBar {}
        Keys.onReturnPressed: ed.gotoMatch(currentIndex, false)
        Keys.onEnterPressed: ed.gotoMatch(currentIndex, false)
        Keys.onEscapePressed: findField.input.forceActiveFocus()
        Keys.onUpPressed: { if (currentIndex <= 0) findField.input.forceActiveFocus(); else { decrementCurrentIndex(); ed.gotoMatch(currentIndex, true); } }
        Keys.onDownPressed: { incrementCurrentIndex(); ed.gotoMatch(currentIndex, true); }
        delegate: Rectangle {
            id: rd
            required property int index
            required property var modelData
            readonly property bool sel: !!ed.cur && ed.cur.matchIdx === index
            width: resultsList.width - 8
            height: ed.px(30)
            radius: ed.rc(9)
            color: sel ? ed.selCol : (rdHov.hovered ? ed.hovCol : "transparent")
            Text {
                id: rdNum
                x: 6
                width: ed.px(46)
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: rd.modelData.l + 1
                font.family: ed.monoFont
                font.pixelSize: ed.px(11)
                color: rd.sel ? ed.cPrimary : ed.cMuted
            }
            Text {
                anchors.left: rdNum.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: rd.modelData.html
                textFormat: Text.StyledText
                elide: Text.ElideRight; RcUi.Marquee {}
                maximumLineCount: 1
                font.family: ed.monoFont
                font.pixelSize: ed.px(11.5)
                color: ed.cOnSurfVar
            }
            HoverHandler { id: rdHov; cursorShape: Qt.PointingHandCursor }
            MouseArea { anchors.fill: parent; onClicked: { resultsList.currentIndex = rd.index; ed.gotoMatch(rd.index, false); } }
        }
    }
    WheelCatcher { flick: resultsList }
}
