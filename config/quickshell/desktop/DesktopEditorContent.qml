import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../desktop"

// Plasma-like desktop editor: toolbar over the zoomed desktop, explorer dock, bar settings
Item {
    id: desktopEditorContent
    anchors.fill: parent
    // the dim itself is drawn by DesktopEditBackdrop, under the widgets
    MouseArea { anchors.fill: parent; onClicked: { desktopEditorPopup.selectedType = ""; globalState.barEditEdge = ""; globalState.barPickPosition = false; } }

    DesktopEditPreview { id: previewBox }

    // One side menu at a time; the module explorer keeps the bar selected and hides its settings dialog
    function closeOthers(keep) {
        if (keep !== "explorer" && keep !== "bar" && globalState.editExplorer !== "") globalState.editExplorer = "";
        if (keep === "explorer" && globalState.editExplorer === "widgets" && globalState.barEditEdge !== "") globalState.barEditEdge = "";
        if (keep !== "explorer" && keep !== "bar" && globalState.barEditEdge !== "") globalState.barEditEdge = "";
        if (keep === "bar" && globalState.editExplorer === "widgets") globalState.editExplorer = "";
        if (keep !== "desktop" && globalState.editDesktopConfigOpen) globalState.editDesktopConfigOpen = false;
        if (keep !== "taskbar" && globalState.taskbarConfigOpen) globalState.taskbarConfigOpen = false;
        if (keep !== "wifi" && globalState.wifiConfigOpen) globalState.wifiConfigOpen = false;
    }
    Connections {
        target: globalState
        function onEditExplorerChanged() { if (globalState.editExplorer !== "") desktopEditorContent.closeOthers("explorer"); }
        function onBarEditEdgeChanged() { if (globalState.barEditEdge !== "") desktopEditorContent.closeOthers("bar"); }
        function onEditDesktopConfigOpenChanged() { if (globalState.editDesktopConfigOpen) desktopEditorContent.closeOthers("desktop"); }
        function onTaskbarConfigOpenChanged() { if (globalState.taskbarConfigOpen) desktopEditorContent.closeOthers("taskbar"); }
        function onWifiConfigOpenChanged() { if (globalState.wifiConfigOpen) desktopEditorContent.closeOthers("wifi"); }
    }

    DesktopEditorTopBar { id: desktopEditorTopBar }

    DesktopEditorMenu { id: desktopEditorMainMenu }

    EditorExplorerDock { id: editorExplorerDock }

    BarSettingsDialog { id: barSettingsDialog }

    BarMoveIndicators {}

    TaskbarConfigDialog {}
    WifiConfigDialog {}
}
