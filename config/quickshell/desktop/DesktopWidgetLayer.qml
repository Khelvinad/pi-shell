import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../widgets"
import "../panels"
import "WidgetTypes.js" as WT
import "../ui/SvgPaths.js" as SvgPaths

PanelWindow {
    id: desktopWidgetLayer
    property alias bigTimeWidgetRoot: bigTimeWidgetRoot
    property alias digiClockWidgetRoot: digiClockWidgetRoot
    property alias calWidgetRootDesktop: calWidgetRootDesktop
    property alias chargeWidgetRoot: chargeWidgetRoot
    property alias clockDetailWidgetRoot: clockDetailWidgetRoot
    property alias clockWidgetRootDesktop: clockWidgetRootDesktop
    property alias countdownWidgetRoot: countdownWidgetRoot
    property alias cpuWidgetRoot: cpuWidgetRoot
    property alias dateWidgetRoot: dateWidgetRoot
    property alias diskWidgetRoot: diskWidgetRoot
    property alias gpuWidgetRoot: gpuWidgetRoot
    property alias lyricsBubbleWidgetRoot: lyricsBubbleWidgetRoot
    property alias lyricsCardWidgetRoot: lyricsCardWidgetRoot
    property alias lyricsLineWidgetRoot: lyricsLineWidgetRoot
    property alias lyricsPlainWidgetRoot: lyricsPlainWidgetRoot
    property alias mediaPillWidgetRoot: mediaPillWidgetRoot
    property alias musicWidgetRoot: musicWidgetRoot
    property alias ramWidgetRoot: ramWidgetRoot
    property alias sysWidgetRoot: sysWidgetRoot
    property alias weatherDetailWidgetRoot: weatherDetailWidgetRoot
    property alias weatherPillsWidgetRoot: weatherPillsWidgetRoot
    property alias weatherWidgetRoot: weatherWidgetRoot
    WlrLayershell.namespace: "quickshell:desktop-widgets"
    WlrLayershell.layer: globalState.desktopEditMode ? WlrLayer.Overlay : WlrLayer.Bottom
    anchors.top:    true
    anchors.bottom: true
    anchors.left:   true
    anchors.right:  true
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    function editEdgeRoom(e) { var s = unifiedFrame.barEdges.edgeSize(e); return s > 0 ? s + 12 : 0; }
    property real editBarDialogW: 540
    property real editBarDialogH: 320
    // bar settings dialog: always on a side (left bar → left, else right), hidden under the module explorer
    readonly property string editDialogEdge: (globalState.desktopEditMode && globalState.barEditEdge !== "" && globalState.editExplorer !== "modules")
                                             ? (globalState.barEditEdge === "left" ? "left" : "right") : ""
    function editSideExtra(e) {
        var x = 0;
        if (e === "left" && globalState.editExplorer !== "") x += 360 + 24;
        if (editDialogEdge === e) x += editBarDialogW + 24;
        if (e === "right" && globalState.editDesktopConfigOpen) x += 300 + 24;
        if (e === "right" && globalState.taskbarConfigOpen) x += 400 + 24;
        if (e === "right" && globalState.wifiConfigOpen) x += 340 + 24;
        return x;
    }
    property real editPreviewReservedRight: 40 + editEdgeRoom("right") + editSideExtra("right")
    property real editPreviewReservedLeft:  40 + editEdgeRoom("left") + editSideExtra("left")
    property real editPreviewTop:    Math.max(40, editEdgeRoom("top") + editSideExtra("top"))
    property real editPreviewBottom: Math.max(40, editEdgeRoom("bottom") + editSideExtra("bottom"))
    Behavior on editPreviewTop    { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasized } }
    Behavior on editPreviewBottom { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasized } }
    Behavior on editPreviewReservedRight { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasized } }
    Behavior on editPreviewReservedLeft  { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasized } }
    readonly property real editPreviewOuterPad: 40
    readonly property real editPreviewTopBarBlockH: 50
    readonly property real editPreviewMaxW: Math.max(200, width  - editPreviewReservedRight - editPreviewReservedLeft - editPreviewOuterPad)
    readonly property real editPreviewMaxH: Math.max(150, height - editPreviewTopBarBlockH - editPreviewTop - editPreviewBottom)
    readonly property real editPreviewScale: Math.min(editPreviewMaxW / width, editPreviewMaxH / height)
    readonly property real editPreviewBoxW: width  * editPreviewScale
    readonly property real editPreviewBoxH: height * editPreviewScale
    readonly property real editPreviewBoxX: editPreviewReservedLeft + (width - editPreviewBoxW - editPreviewReservedLeft - editPreviewReservedRight) / 2
    readonly property real editPreviewBoxY: editPreviewTop + editPreviewTopBarBlockH + (height - editPreviewTop - editPreviewBottom - editPreviewTopBarBlockH - editPreviewBoxH) / 2
    property real editT: globalState.desktopEditMode ? 1 : 0
    Behavior on editT { NumberAnimation { duration: 460; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
    readonly property real animScale: 1 + (editPreviewScale - 1) * editT
    readonly property real animBoxX: editPreviewBoxX * editT
    readonly property real animBoxY: (editPreviewBoxY + editEnterOffset) * editT
    readonly property real widgetBoxX: animBoxX + parallaxLayer.wOffX * (1 - editT)
    readonly property real widgetBoxY: animBoxY + parallaxLayer.wOffY * (1 - editT)
    property real editEnterOffset: 0
    property real editEnterOpacity: 1
    readonly property real editMenuSlideFrom: -18
    property real editMenuOffset: 0
    ParallelAnimation {
        id: editEnterAnim
        NumberAnimation { target: desktopWidgetLayer; property: "editEnterOffset"; from: 46; to: 0; duration: 520; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate }
        NumberAnimation { target: desktopWidgetLayer; property: "editEnterOpacity"; from: 0; to: 1; duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate }
        NumberAnimation { target: desktopWidgetLayer; property: "editMenuOffset"; from: desktopWidgetLayer.editMenuSlideFrom; to: 0; duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate }
    }
    Connections {
        target: globalState
        function onDesktopEditModeChanged() {
            desktopWidgetLayer.alloyUndo = [];
            desktopWidgetLayer.alloyRedo = [];
            desktopWidgetLayer.keepWidgetsOnScreen();
            if (globalState.desktopEditMode) editEnterAnim.restart();
            else { editEnterAnim.stop(); desktopWidgetLayer.editEnterOffset = 0; desktopWidgetLayer.editEnterOpacity = 1; desktopWidgetLayer.editMenuOffset = 0; }
        }
    }

    mask: Region { item: !globalState.desktopEditMode ? desktopEmptyClickArea : null }

    readonly property real gridCell: 55
    readonly property real widgetGap: 8

    property real desktopGaugeWavePhase: 0
    Timer {
        interval: 40
        repeat: true
        running: (globalState.cpuWidgetEnabled || globalState.ramWidgetEnabled || globalState.diskWidgetEnabled) && !globalState.lockScreenActive && !globalState.wpFullscreenActive
        onTriggered: desktopWidgetLayer.desktopGaugeWavePhase = (desktopWidgetLayer.desktopGaugeWavePhase + 0.10) % (Math.PI * 2)
    }
    property var gridWidgets: WT.gridOrder.map(function (t) {
        return { item: desktopWidgetLayer[WT.rootName(t)], xProp: WT.prop(t, "X"), yProp: WT.prop(t, "Y"), enabledProp: WT.prop(t, "Enabled") };
    })
    property var alloyUndo: []
    property var alloyRedo: []
    function alloyWidgetSnapshot() {
        var snap = {};
        WT.types.forEach(function(t) {
            ["X", "Y", "W", "H", "Scale"].forEach(function(f) {
                var k = WT.prop(t, f);
                if (k && typeof globalState[k] === "number" && isFinite(globalState[k])) snap[k] = globalState[k];
            });
        });
        return snap;
    }
    function alloyRecordWidgetChange(before) {
        if (!globalState.desktopEditMode || !before || JSON.stringify(before) === JSON.stringify(alloyWidgetSnapshot())) return;
        alloyUndo = alloyUndo.concat([before]).slice(-30);
        alloyRedo = [];
    }
    function alloyApplyWidgetSnapshot(snap) {
        Object.keys(snap).forEach(function(k) { globalState[k] = snap[k]; });
        keepWidgetsOnScreen();
        savePrefs();
    }
    function alloyUndoWidget() {
        if (!alloyUndo.length) return;
        var before = alloyUndo[alloyUndo.length - 1];
        alloyRedo = alloyRedo.concat([alloyWidgetSnapshot()]).slice(-30);
        alloyUndo = alloyUndo.slice(0, -1);
        alloyApplyWidgetSnapshot(before);
    }
    function alloyRedoWidget() {
        if (!alloyRedo.length) return;
        var after = alloyRedo[alloyRedo.length - 1];
        alloyUndo = alloyUndo.concat([alloyWidgetSnapshot()]).slice(-30);
        alloyRedo = alloyRedo.slice(0, -1);
        alloyApplyWidgetSnapshot(after);
    }
    property alias placement: widgetPlacement
    property alias resizer: widgetResizer
    WidgetPlacement { id: widgetPlacement }
    WidgetResizer { id: widgetResizer }
    function keepWidgetsOnScreen() {
        var moved = false;
        for (var i = 0; i < gridWidgets.length; i++) {
            var gw = gridWidgets[i];
            if (!globalState[gw.enabledProp]) continue;
            var c = widgetPlacement.clamp(gw.item, globalState[gw.xProp], globalState[gw.yProp]);
            var nx = Math.round(c.x), ny = Math.round(c.y);
            if (nx !== globalState[gw.xProp]) { globalState[gw.xProp] = nx; moved = true; }
            if (ny !== globalState[gw.yProp]) { globalState[gw.yProp] = ny; moved = true; }
        }
        if (moved) savePrefs();
    }

    function otherGridWidgets(exclude) {
        return gridWidgets.filter(function (gw) {
            return gw.item !== exclude && globalState[gw.enabledProp];
        });
    }
    Item {
        id: desktopEmptyClickArea
        anchors.fill: parent
        MouseArea {
            id: desktopEmptyRightClick
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onPressed: (mouse) => {
                if (globalState.lockScreenActive || globalState.desktopEditMode) return;
                desktopEmptyContextMenu.openAt(mouse.x, mouse.y);
            }
        }
    }

    // Edit mode lifts this surface to Overlay, so the cava is drawn here (behind or in front of the widgets)
    DesktopCavaVis {
        anchors.fill: parent
        visible: globalState.desktopCavaEnabled && globalState.desktopEditMode && !globalState.desktopCavaFront
    }

    DesktopMusicWidget { id: musicWidgetRoot }

    DesktopWeatherWidget { id: weatherWidgetRoot }

    DesktopClockWidget { id: clockWidgetRootDesktop }

    DesktopCalendarWidget { id: calWidgetRootDesktop }

    ClockDetailWidget { id: clockDetailWidgetRoot }

    WeatherDetailWidget { id: weatherDetailWidgetRoot }


    MetricGaugeWidget { id: cpuWidgetRoot; key: "cpu"; percent: globalState.cpuPercent; gw: 80.86; gh: 78.3; gx: 9.57; gy: 8.11
        shapePath: SvgPaths.pentagon }

    MetricGaugeWidget { id: ramWidgetRoot; key: "ram"; percent: globalState.ramPercent; gw: 80; gh: 80; gx: 10; gy: 10
        shapePath: SvgPaths.arch }

    MetricGaugeWidget { id: diskWidgetRoot; key: "disk"; percent: globalState.diskPercent; gw: 76.06; gh: 76.08; gx: 11.98; gy: 11.96
        shapePath: SvgPaths.flower }

    readonly property color exprDark: globalState.glassMode ? ga(containerDark(pal.secondaryCont), currentFrameOpacity()) : containerDark(pal.secondaryCont)

    SysWidget { id: sysWidgetRoot }

    GpuWidget { id: gpuWidgetRoot }

    ChargeWidget { id: chargeWidgetRoot }

    DateWidget { id: dateWidgetRoot }

    BigTimeWidget { id: bigTimeWidgetRoot }

    DigiClockWidget { id: digiClockWidgetRoot }

    MediaPillWidget { id: mediaPillWidgetRoot }

    CountdownWidget { id: countdownWidgetRoot }

    WeatherPillsWidget { id: weatherPillsWidgetRoot }

    LyricsCardWidget { id: lyricsCardWidgetRoot }

    LyricsLineWidget { id: lyricsLineWidgetRoot }

    LyricsBubbleWidget { id: lyricsBubbleWidgetRoot }

    LyricsPlainWidget { id: lyricsPlainWidgetRoot }

    DesktopCavaVis {
        anchors.fill: parent
        visible: globalState.desktopCavaEnabled && globalState.desktopEditMode && globalState.desktopCavaFront
    }

    RevealLayer {}
}
