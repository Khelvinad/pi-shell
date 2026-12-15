import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

Rectangle {
    id: settingsButton
    visible: globalState.barModules.settings
    implicitWidth: 28
    implicitHeight: 28
    radius: m3.cBar(14)
    Layout.alignment: Qt.AlignCenter

    color: {
        if (globalState.mediaMenuOpen) return pal.primaryCont;
        if (parent && parent.pillsOn) return "transparent";
        return settingsHover.hovered ? pal.surfaceElevated : "transparent";
    }
    Behavior on color { M3ColorAnim {} }

    Text {
        anchors.centerIn: parent
        text: "\ue8b8"
        font.family: "Material Symbols Rounded"
        font.pixelSize: 17
        color: globalState.mediaMenuOpen ? pal.primary : pal.colorOnSurfVar
        Behavior on color { M3ColorAnim {} }
    }

    HoverHandler { id: settingsHover; cursorShape: Qt.PointingHandCursor }
    TapHandler {
        acceptedButtons: Qt.LeftButton
        onTapped: {
            if (globalState.mediaMenuOpen) {
                globalState.mediaPinned = false
                globalState.mediaMenuOpen = false
            } else {
                globalState.closeOthers("media")
                globalState.rightPanelPage = 0
                globalState.mediaMenuOpen = true
            }
        }
    }
}
