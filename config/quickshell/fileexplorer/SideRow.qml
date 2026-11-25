import QtQuick
import QtQuick.Window
import "../appkit"
import "../ui" as RcUi

Item {
    id: sr
    readonly property var fm: Window.window
    property string glyph: "folder"
    property string label: ""
    property string path: ""
    property bool active: false
    property string badge: ""
    property real indent: 0
    property int chevron: -1
    property real usage: -1
    property bool droppable: true
    property color glyphColor: fm.cOnSurfVar
    default property alias extra: srRight.data
    signal clicked()
    signal rightClicked(real gx, real gy)
    signal middleClicked()
    signal toggled()
    width: parent ? parent.width : 200
    height: usage >= 0 ? fm.px(54) : fm.px(42)
    // M3 navigation-drawer pill (same shape as Settings / Music rails)
    Rectangle {
        id: srPill
        anchors.fill: parent
        anchors.leftMargin: fm.px(12)
        anchors.rightMargin: fm.px(12)
        anchors.topMargin: 1
        anchors.bottomMargin: 1
        radius: fm.rc(height / 2)
        color: srDrop.containsDrag ? fm.selStrong
             : sr.active ? fm.cSecCont
             : (srHov.hovered ? fm.ga(fm.cOnSurface, 0.08) : "transparent")
        Behavior on color { ColorAnimation { duration: fm.themeSwitching ? 0 : 180; easing.type: Easing.OutCubic } }
    }
    Glyph {
        id: srIco
        x: (sr.chevron >= 0 ? fm.px(42) : fm.px(28)) + sr.indent
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: sr.usage >= 0 ? -5 : 0
        text: sr.glyph
        size: fm.px(20)
        color: sr.active ? fm.m3OnSecCont : sr.glyphColor
    }
    Text {
        id: srTxt
        x: srIco.x + srIco.width + fm.px(12)
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: sr.usage >= 0 ? -5 : 0
        width: Math.max(10, srRight.x - x - 6)
        text: sr.label
        elide: Text.ElideRight; RcUi.Marquee {}
        font.family: fm.fontB
        font.pixelSize: fm.px(13.5)
        font.weight: sr.active ? Font.DemiBold : Font.Medium
        color: sr.active ? fm.m3OnSecCont : fm.cOnSurfVar
    }
    Rectangle {
        visible: sr.usage >= 0
        x: srTxt.x
        y: srTxt.y + srTxt.height + 4
        width: srTxt.width
        height: 4
        radius: fm.rc(2)
        color: fm.trackCol
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, sr.usage))
            height: parent.height
            radius: fm.rc(2)
            color: sr.usage > 0.9 ? fm.cError : fm.cPrimary
        }
    }
    HoverHandler { id: srHov; cursorShape: Qt.PointingHandCursor }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: (m) => {
            if (m.button === Qt.RightButton) { var g = mapToItem(null, m.x, m.y); sr.rightClicked(g.x, g.y); }
            else if (m.button === Qt.MiddleButton) sr.middleClicked();
            else sr.clicked();
        }
    }
    DropArea {
        id: srDrop
        anchors.fill: parent
        enabled: sr.droppable && sr.path !== ""
        onEntered: (d) => { if (!d.hasUrls) d.accepted = false; }
        onDropped: (d) => fm.handleDrop(d, sr.path, srDrop)
    }
    Item {
        visible: sr.chevron >= 0
        x: fm.px(18) + sr.indent
        width: 22
        height: parent.height
        Glyph {
            anchors.centerIn: parent
            text: "chevron_right"
            size: fm.px(17)
            color: chevHov.hovered ? fm.cOnSurface : fm.cMuted
            rotation: sr.chevron === 1 ? 90 : 0
            Behavior on rotation { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }
        HoverHandler { id: chevHov; cursorShape: Qt.PointingHandCursor }
        MouseArea { anchors.fill: parent; onClicked: sr.toggled() }
    }
    Row {
        id: srRight
        anchors.right: parent.right
        anchors.rightMargin: fm.px(22)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Text {
            visible: sr.badge !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: sr.badge
            font.family: fm.fontB
            font.pixelSize: fm.px(10.5)
            font.weight: Font.DemiBold
            color: fm.cMuted
        }
    }
}
