import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../settings"
import "WidgetTypes.js" as WT

PanelWindow {
    id: desktopPopupsWindow
    property alias desktopEditorPopup: desktopEditorPopup
    property alias desktopResizeOverlay: desktopResizeOverlay
    property alias desktopWidgetMenu: desktopWidgetMenu
    // edit mode: Overlay, above the widgets (hyprland.lua gives quickshell:editor order -1)
    WlrLayershell.namespace: "quickshell:editor"
    WlrLayershell.layer: (globalState.desktopEditMode && !globalState.lockScreenActive) ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: (globalState.desktopEditMode && (globalState.taskbarConfigOpen || globalState.editExplorer !== ""))
                                 ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    readonly property bool popupsNeeded: desktopWidgetMenu.targetItem !== null
    || globalState.desktopEditMode
    || globalState.desktopEditPrep
    || desktopResizeOverlay.active
    readonly property bool fullSized: width > 100 && height > 100
    function tryCommitEdit() {
        if (globalState.desktopEditPrep && fullSized) Qt.callLater(globalState.commitDesktopEditEnter);
    }
    onFullSizedChanged: tryCommitEdit()
    Connections {
        target: globalState
        function onDesktopEditPrepChanged() {
            if (globalState.desktopEditPrep) { desktopPopupsWindow.tryCommitEdit(); editPrepFallback.restart(); }
            else editPrepFallback.stop();
        }
    }
    Timer { id: editPrepFallback; interval: 250; onTriggered: globalState.commitDesktopEditEnter() }
    anchors.top:    true
    anchors.left:   true
    anchors.bottom: true
    anchors.right:  true
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: popupsNeeded

    DesktopWidgetMenu { id: desktopWidgetMenu }

    Item {
        id: desktopEditorPopup
        anchors.fill: parent
        z: 997
        visible: globalState.desktopEditMode

        property string selectedType: ""
        property string _pendingType: ""
        property string openSection: "quick"
        onVisibleChanged: if (!visible) { selectedType = ""; _pendingType = ""; }
        function openWidgetConfig(type) {
            _pendingType = type;
            widgetConfigOpenTimer.restart();
        }
        Timer {
            id: widgetConfigOpenTimer
            interval: 280
            onTriggered: {
                if (globalState.desktopEditPrep) { restart(); return; }
                if (globalState.desktopEditMode && desktopEditorPopup._pendingType !== "")
                desktopEditorPopup.selectedType = desktopEditorPopup._pendingType;
                desktopEditorPopup._pendingType = "";
            }
        }
        Connections {
            target: globalState
            function onDesktopEditModeChanged() { if (!globalState.desktopEditMode) desktopEditorPopup.selectedType = ""; }
        }

        EditBarEdges { id: editBarEdges }

        function toggleDesktopWidget(ep) {
            globalState[ep] = !globalState[ep];
            if (globalState[ep]) {
                var gws = desktopWidgetLayer.gridWidgets;
                for (var gi = 0; gi < gws.length; gi++) {
                    if (gws[gi].enabledProp !== ep) continue;
                    var p = desktopWidgetLayer.placement.place(gws[gi].item, globalState[gws[gi].xProp], globalState[gws[gi].yProp]);
                    globalState[gws[gi].xProp] = Math.round(p.x);
                    globalState[gws[gi].yProp] = Math.round(p.y);
                    break;
                }
            }
            savePrefs();
        }
        property var widgetList: WT.pickerOrder.map(function (t) { return { type: t, enabledProp: WT.prop(t, "Enabled") }; })

        Loader {
            anchors.fill: parent
            active: desktopEditorPopup.visible
            source: Qt.resolvedUrl("DesktopEditorContent.qml")
        }
    }

    // the bars (and their resize grips) stay clickable through the editor, which now sits above the frame
    readonly property real _cut: desktopEditorPopup.visible ? 10 * editBarEdges.k : 0
    function _barCut(sz) { return (desktopEditorPopup.visible && sz > 0) ? sz + _cut : 0; }
    mask: Region {
        item: desktopWidgetMenu.targetItem !== null ? desktopWidgetMenu : null
        Region { item: desktopEditorPopup.visible ? desktopEditorPopup : null }
        Region { item: desktopResizeOverlay.active ? desktopResizeOverlay : null }
        Region { intersection: Intersection.Subtract; x: 0; y: 0; width: desktopPopupsWindow.width; height: desktopPopupsWindow._barCut(editBarEdges.sTop) }
        Region { intersection: Intersection.Subtract; x: 0; width: desktopPopupsWindow.width; height: desktopPopupsWindow._barCut(editBarEdges.sBottom); y: desktopPopupsWindow.height - height }
        Region { intersection: Intersection.Subtract; x: 0; y: 0; height: desktopPopupsWindow.height; width: desktopPopupsWindow._barCut(editBarEdges.sLeft) }
        Region { intersection: Intersection.Subtract; y: 0; height: desktopPopupsWindow.height; width: desktopPopupsWindow._barCut(editBarEdges.sRight); x: desktopPopupsWindow.width - width }
        // during a bar drag the editor passes input to the frame, or leaving the bar strip cancels the drag
        Region { intersection: Intersection.Subtract; x: 0; y: 0; width: globalState.barEditHeld ? desktopPopupsWindow.width : 0; height: globalState.barEditHeld ? desktopPopupsWindow.height : 0 }
    }

    DesktopResizeOverlay { id: desktopResizeOverlay }

    RevealLayer {}
}
