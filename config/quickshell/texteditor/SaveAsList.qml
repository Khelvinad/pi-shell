pragma ComponentBehavior: Bound
import QtQuick
import "../ui" as RcUi
import QtQuick.Controls
import "../appkit"

Rectangle {
    required property var ed
    required property var dlgLayer
    visible: ed.dlgKind === "saveas"
    width: parent.width
    height: ed.px(230)
    radius: ed.rc(16)
    color: ed.ga(ed.cOnSurfVar, 0.05)
    clip: true
    ListView {
        RcUi.RoundClip { target: saList }
        id: saList
        anchors.fill: parent
        anchors.margins: 4
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        model: ed.saVisible
        ScrollBar.vertical: TeScrollBar {}
        delegate: Rectangle {
            id: sr
            required property var modelData
            width: saList.width - 6
            height: ed.px(30)
            radius: ed.rc(10)
            color: srHov.hovered ? ed.hovCol : (!sr.modelData.d && dlgLayer.dlgField.text === sr.modelData.n ? ed.selCol : "transparent")
            opacity: sr.modelData.d ? 1 : 0.85
            Glyph { id: srIco; x: 10; anchors.verticalCenter: parent.verticalCenter; text: sr.modelData.d ? "folder" : ed.fileIcon(sr.modelData.n); size: ed.px(16); color: sr.modelData.d ? ed.cPrimary : ed.cMuted }
            Text {
                anchors.left: srIco.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: sr.modelData.n
                elide: Text.ElideMiddle; RcUi.Marquee {}
                font.family: ed.fontB
                font.pixelSize: ed.px(12.5)
                color: sr.modelData.d ? ed.cOnSurface : ed.cOnSurfVar
            }
            HoverHandler { id: srHov; cursorShape: Qt.PointingHandCursor }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (sr.modelData.d) ed.saGo(sr.modelData.p);
                    else { dlgLayer.dlgField.text = sr.modelData.n; dlgLayer.dlgField.input.forceActiveFocus(); }
                }
                onDoubleClicked: if (!sr.modelData.d) ed.acceptDlg(sr.modelData.n)
            }
        }
    }
    WheelCatcher { flick: saList }
    Text {
        anchors.centerIn: parent
        visible: saList.count === 0
        text: ed.tx("Carpeta vacía", "Empty folder")
        font.family: ed.fontB
        font.pixelSize: ed.px(12)
        color: ed.cMuted
    }
}
