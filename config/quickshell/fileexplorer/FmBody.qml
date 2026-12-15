import QtQuick
import QtQuick.Controls
import "../appkit"

Item {
    id: body
    property alias tabRep: tabRep
    property alias details: details
    required property var fm
    anchors.top: fm.header.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom

    Sidebar { id: sidebar; fm: body.fm }
    MouseArea {
        x: fm.sideW - 4
        width: 8
        height: parent.height
        hoverEnabled: true
        cursorShape: Qt.SplitHCursor
        onPositionChanged: (m) => { if (pressed) fm.sideW = Math.max(170, Math.min(420, mapToItem(body, m.x, 0).x)); }
    }

    // Content pane: rounded surface card floating on the window tone (Settings / Music frame)
    Item {
        id: mainArea
        readonly property real gap: fm.px(12)
        x: fm.sideW
        y: 0
        width: body.width - x - gap - (details.visible ? details.width + gap : 0)
        height: body.height - gap - (pickBar.visible ? pickBar.height : 0)
        Rectangle { anchors.fill: parent; radius: fm.rc(fm.px(12)); color: fm.bgPane; border.width: 1; border.color: fm.ga(fm.cMuted, fm.alloyLine * 0.45) }
        Repeater {
            id: tabRep
            model: fm.tabsModel
            onItemAdded: fm.updateWatch()
            delegate: TabPage {
                required property int index
                required property var model
                tabIndex: index
                startPath: model.startPath
                x: fm.px(10)
                y: fm.px(10)
                width: mainArea.width - fm.px(20)
                height: mainArea.height - fm.px(20)
                visible: index === fm.curTab
            }
        }
    }

    DetailsPanel { id: details; fm: body.fm }

    PickerBar {
        id: pickBar
        fm: body.fm
        x: fm.sideW
        width: body.width - x - mainArea.gap
        anchors.bottom: parent.bottom
    }
}
