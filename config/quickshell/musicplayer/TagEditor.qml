import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../appkit"

Item {
    id: edLayer
    property alias edFoot: edFoot
    property alias edHead: edHead
    required property var mp
    anchors.fill: parent
    z: 120
    visible: opacity > 0.01
    opacity: mp.edOpen ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    Rectangle { anchors.fill: parent; color: mp.glass ? "transparent" : Qt.rgba(0, 0, 0, mp.light ? 0.25 : 0.5) }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => {}; onClicked: if (!mp.edSaving) mp.edOpen = false }

    Rectangle {
        id: edCard
        anchors.centerIn: parent
        width: Math.min(parent.width - mp.px(48), mp.px(880))
        height: Math.min(parent.height - mp.px(48), mp.px(660))
        radius: mp.rc(28)
        color: mp.bgPop
        border.width: 1
        border.color: mp.lineCol
        scale: mp.edOpen ? 1 : 0.95
        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => {} }

        TagEditorHead { id: edHead; mp: edLayer.mp; edLayer: edLayer }

        TagInfoTab { id: edInfoTab; mp: edLayer.mp; edLayer: edLayer }

        TagLyricsTab { id: edLyrTab; mp: edLayer.mp; edLayer: edLayer }

        TagEditorFooter { id: edFoot; mp: edLayer.mp; edLayer: edLayer }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: mp.bgPop
            visible: mp.edLoading
            MorphLoader { mp: edLayer.mp; anchors.centerIn: parent; size: mp.px(56); fillColor: mp.cPrimary; running: parent.visible }
        }
    }
    Shortcut { sequence: "Ctrl+Return"; enabled: mp.edOpen; onActivated: mp.edSave() }
}
