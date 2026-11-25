import QtQuick
import QtQuick.Window
import "../appkit"
import "../ui" as RcUi

Item {
    id: mr
    readonly property var fm: Window.window
    property var entry: null
    property bool isCur: false
    property bool sel: false
    property bool focused: true
    property bool clickable: false
    property bool dropHover: false
    property bool cut: false
    signal clicked()
    height: fm.px(30)
    opacity: cut ? 0.5 : 1
    readonly property bool strong: isCur && focused
    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 2
        anchors.rightMargin: 2
        anchors.topMargin: 1
        anchors.bottomMargin: 1
        radius: fm.rc(9)
        color: mr.dropHover ? fm.selStrong
             : mr.isCur ? (mr.focused ? fm.cPrimary : fm.ga(fm.cPrimary, 0.28))
             : mr.sel ? fm.selCol
             : (mrHov.hovered ? fm.hovCol : "transparent")
        Behavior on color { ColorAnimation { duration: fm.themeSwitching ? 0 : 110 } }
    }
    Rectangle {
        visible: mr.sel
        x: 5
        anchors.verticalCenter: parent.verticalCenter
        width: 3
        height: parent.height - 12
        radius: fm.rc(2)
        color: mr.strong ? fm.cOnPrimary : fm.cPrimary
    }
    Glyph {
        id: mrIco
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        text: fm.catIcon(mr.entry)
        size: fm.px(17)
        color: mr.strong ? fm.cOnPrimary : fm.catColor(mr.entry ? mr.entry.c : "file")
    }
    Text {
        x: mrIco.x + mrIco.width + 8
        anchors.verticalCenter: parent.verticalCenter
        width: mrSub.x - x - 8
        text: mr.entry ? mr.entry.n : ""
        elide: Text.ElideRight; RcUi.Marquee {}
        font.family: fm.fontB
        font.pixelSize: fm.px(12.5)
        font.weight: mr.isCur ? Font.DemiBold : Font.Medium
        color: mr.strong ? fm.cOnPrimary : ((mr.entry && mr.entry.h) ? fm.cMuted : fm.cOnSurface)
    }
    Text {
        id: mrSub
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: !mr.entry ? "" : (mr.entry.d ? (mr.entry.k === undefined || mr.entry.k < 0 ? "" : String(mr.entry.k)) : fm.fmtSize(mr.entry.s))
        font.family: fm.fontB
        font.pixelSize: fm.px(10.5)
        color: mr.strong ? fm.ga(fm.cOnPrimary, 0.8) : fm.cMuted
    }
    HoverHandler { id: mrHov; cursorShape: mr.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor }
    MouseArea { anchors.fill: parent; enabled: mr.clickable; onClicked: mr.clicked() }
}
