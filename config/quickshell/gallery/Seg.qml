import QtQuick
import QtQuick.Window
import "../appkit"

Row {
    id: seg
    readonly property var gal: Window.window
    property var options: []
    property var current
    signal picked(var value)
    spacing: 3
    Repeater {
        model: seg.options
        delegate: Rectangle {
            id: sgc
            required property var modelData
            required property int index
            readonly property bool sel: seg.current === modelData.value
            readonly property bool first: index === 0
            readonly property bool last: index === seg.options.length - 1
            height: gal.px(36)
            width: sgRow.width + gal.px(30)
            readonly property real rL: gal.rc(sel ? height / 2 : (first ? height / 2 : 6))
            readonly property real rR: gal.rc(sel ? height / 2 : (last ? height / 2 : 6))
            topLeftRadius: rL; bottomLeftRadius: rL; topRightRadius: rR; bottomRightRadius: rR
            color: sel ? gal.cPrimary : (sgHov.hovered ? Qt.lighter(gal.trackCol, 1.6) : gal.trackCol)
            Behavior on color { ColorAnimation { duration: gal.themeSwitching ? 0 : 200; easing.type: Easing.OutCubic } }
            Row {
                id: sgRow
                anchors.centerIn: parent
                spacing: 6
                Glyph { visible: !!sgc.modelData.icon; anchors.verticalCenter: parent.verticalCenter; text: sgc.modelData.icon || ""; size: gal.px(18); color: sgc.sel ? gal.cOnPrimary : gal.cOnSurfVar }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: sgc.modelData.label
                    font.family: gal.fontB; font.pixelSize: gal.px(13)
                    font.weight: sgc.sel ? Font.DemiBold : Font.Medium
                    color: sgc.sel ? gal.cOnPrimary : gal.cOnSurfVar
                }
            }
            HoverHandler { id: sgHov; cursorShape: Qt.PointingHandCursor }
            MouseArea { anchors.fill: parent; onClicked: if (!sgc.sel) seg.picked(sgc.modelData.value) }
        }
    }
}
