import QtQuick
import Quickshell
import ".."
import "../widgets"

// Free-size lyrics with no card: current line big, next line (or its translation) small below
DesktopWidgetFrame {
    id: lyricsPlainWidgetRoot
    dwOn: globalState.lyricsPlainWidgetEnabled
    resizable: true
    readonly property bool ownShadow: true
    readonly property bool live: visible && dwOn && !globalState.lockScreenActive && !globalState.wpFullscreenActive
    x: globalState.lyricsPlainWidgetX
    y: globalState.lyricsPlainWidgetY
    width:  globalState.lyricsPlainWidgetW
    height: globalState.lyricsPlainWidgetH
    // Tall widget docked to the left/right of the free desktop area (screen minus bars): text hugs that side
    readonly property string dockEdge: {
        if (height <= width) return "";
        var a = desktopWidgetLayer.placement.area(), tol = 6;
        if (x <= a.l + tol) return "left";
        if (x + width >= a.r - tol) return "right";
        return "";
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: { if (!globalState.desktopEditMode) desktopWidgetMenu.openFor(lyricsPlainWidgetRoot, "lyrplain"); }
    }
    Loader {
        anchors.fill: parent
        anchors.margins: desktopWidgetLayer.widgetGap
        active: lyricsPlainWidgetRoot.visible
        sourceComponent: Component { LyricsPlainFace { edge: lyricsPlainWidgetRoot.dockEdge } }
    }
}
