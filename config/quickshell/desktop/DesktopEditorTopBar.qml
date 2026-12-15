import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"

Rectangle {
    id: desktopEditorTopBar
    transform: Translate { y: desktopWidgetLayer.editMenuOffset }
    opacity: desktopWidgetLayer.editEnterOpacity
    anchors.bottom: previewBox.top
    anchors.bottomMargin: 10
    anchors.horizontalCenter: previewBox.horizontalCenter
    width: previewBox.width
    height: 44
    radius: m3.cWidget(14)
    color: globalState.glassMode ? ga(pal.alloySurface, 0.87) : pal.alloySurface
    border.width: 1
    border.color: pal.alloyOutline
    MouseArea { anchors.fill: parent }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 12

        Rectangle {
            visible: profileStore.editing !== ""
            Layout.preferredHeight: 26
            Layout.preferredWidth: Math.min(360, edProfileRow.implicitWidth + 20)
            radius: m3.cWidget(13)
            color: ga(pal.primary, 0.18)
            Row {
                id: edProfileRow
                anchors.centerIn: parent
                spacing: 6
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\ue40a"
                    font.family: "Material Symbols Rounded"; font.pixelSize: 15
                    color: pal.primary
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 300)
                    elide: Text.ElideMiddle; Marquee {}
                    text: tr("profile_editing") + ": " + profileName(profileStore.editing)
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                    color: pal.colorOnSurface
                }
            }
        }

        EditToolbarButton {
            icon: "\ue1bd"; label: tr("edit_add_widgets")
            checked: globalState.editExplorer === "widgets"
            onClicked: globalState.editExplorer = checked ? "" : "widgets"
        }
        EditToolbarButton {
            id: addBarBtn
            icon: "\ue145"; label: tr("bar_add"); menu: true
            active: firstFreeBarEdge() !== ""
            checked: addBarMenu.visible
            onClicked: addBarMenu.visible = !addBarMenu.visible
            EditAddBarMenu { id: addBarMenu; anchorItem: addBarBtn }
        }
        EditToolbarButton {
            icon: "\ue429"; label: tr("edit_configure_desktop")
            checked: globalState.editDesktopConfigOpen
            onClicked: {
                globalState.editDesktopConfigOpen = !globalState.editDesktopConfigOpen;
                if (globalState.editDesktopConfigOpen) { globalState.barEditEdge = ""; globalState.taskbarConfigOpen = false; globalState.wifiConfigOpen = false; }
            }
        }
        Item { Layout.fillWidth: true }
        EIconButton {
            icon: "\ue166"
            enabled: desktopWidgetLayer.alloyUndo.length > 0
            onClicked: desktopWidgetLayer.alloyUndoWidget()
        }
        EIconButton {
            icon: "\ue15a"
            enabled: desktopWidgetLayer.alloyRedo.length > 0
            onClicked: desktopWidgetLayer.alloyRedoWidget()
        }
        Text {
            visible: profileStore.editing !== ""
            text: tr("profile_discard")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Medium
            color: pal.error
            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: { profileStore.discardOnExit = true; globalState.toggleDesktopEditMode(); }
            }
        }
        EditToolbarButton {
            icon: "\ue5ca"; label: profileStore.editing !== "" ? tr("profile_save") : tr("desktop_editor_exit")
            filled: true
            onClicked: globalState.toggleDesktopEditMode()
        }
    }
}
