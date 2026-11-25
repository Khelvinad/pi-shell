import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../widgets"
import "../ui/SvgPaths.js" as SvgPaths

Item {
    id: battBulgePopup
    property Item trigger: null
    readonly property Item anchorItem: trigger || barModuleAnchor("battery")
    property alias battPerfBox: battContent.battPerfBox
    readonly property bool isOpen: globalState.battBulgeOpen
    && globalState.moduleOnBars("battery") && !globalState.frameEffectivelyHidden
    readonly property real natW: 300
    readonly property real bulgeW: natW * unifiedFrame.bulgeScale
    readonly property real topH: globalState.hasBattery ? 128 : 76
    readonly property real natDepth: topH + battPerfBox.height + 14
    readonly property bool low: !globalState.batteryPlugged && globalState.batteryPercent <= globalState.battLowThreshold
    readonly property color accent: low ? pal.error : pal.primary
    readonly property string statusText: {
        var st = globalState.batteryStatus;
        if (globalState.batteryCharging) return tr("batt_charging");
        if (st === "Full" || (globalState.batteryPlugged && globalState.batteryPercent >= 100)) return tr("batt_full");
        if (globalState.batteryPlugged) return tr("batt_plugged");
        return tr("batt_discharging");
    }
    readonly property string timeText: {
        var m = globalState.batteryMinutes;
        if (m < 0 || (!globalState.batteryCharging && globalState.batteryPlugged)) return "";
        var h = Math.floor(m / 60), mm = m % 60;
        var t = h > 0 ? (h + " h " + (mm < 10 ? "0" : "") + mm + " min") : (mm + " min");
        return t + " " + (globalState.batteryCharging ? tr("batt_to_full") : tr("batt_left"));
    }

    x: barEdges.bulgeRect.x
    width: barEdges.bulgeRect.width
    height: barEdges.bulgeRect.height
    opacity: isOpen ? 1 : 0
    Behavior on opacity { BulgeFade { opening: battBulgePopup.isOpen } }
    visible: opacity > 0.01
    enabled: isOpen
    y: barEdges.bulgeRect.y
    z: 1000
    clip: true

    function reposition() {
        if (isOpen) unifiedFrame.setBulgeUnder(battBulgePopup, battBulgePopup.anchorItem, natDepth * unifiedFrame.bulgeScale);
    }
    function show() {
        battCloseTimer.stop();
        if (globalState.lockScreenActive) return;
        if (globalState.battBulgeOpen && unifiedFrame.bulgeOwner !== battBulgePopup) globalState.battBulgeOpen = false;
        if (!globalState.battBulgeOpen) {
            globalState.closeOthers("batt"); globalState.battBulgeOpen = true;
            if (!gmPerfReadProc.running && !gmPerfProc.running) gmPerfReadProc.running = true;
        }
        else reposition();
    }
    function scheduleClose() { battCloseTimer.restart(); }
    onIsOpenChanged: {
        if (isOpen) reposition();
        else {
            battCloseTimer.stop();
            if (unifiedFrame.bulgeOwner === battBulgePopup) unifiedFrame.setBulgeUnder(battBulgePopup, battBulgePopup.anchorItem, 0);
        }
    }
    Connections {
        target: unifiedFrame
        function onBulgeOwnerChanged() {
            if (battBulgePopup.isOpen && unifiedFrame.bulgeOwner !== battBulgePopup)
            globalState.battBulgeOpen = false;
        }
        function onBulgeDepthChanged() {
            if (battBulgePopup.isOpen && unifiedFrame.bulgeOwner === battBulgePopup && unifiedFrame.bulgeDepth < 0.5)
            Qt.callLater(battBulgePopup.reposition);
        }
    }
    Connections {
        target: battBulgePopup.anchorItem
        function onWidthChanged() { battBulgePopup.reposition(); }
        function onXChanged()     { battBulgePopup.reposition(); }
        function onHeightChanged() { if (barEdges.bhVert) battBulgePopup.reposition(); }
        function onYChanged()      { if (barEdges.bhVert) battBulgePopup.reposition(); }
    }
    Timer {
        id: battCloseTimer
        interval: unifiedFrame.barHovered ? globalState.bulgeCloseDelay : 320; repeat: false
        onTriggered: { if (!battPopupHover.hovered && !battBulgePopup.anchorItem.battBtnHover.hovered) globalState.battBulgeOpen = false; }
    }
    HoverHandler {
        id: battPopupHover
        onHoveredChanged: { if (hovered) battCloseTimer.stop(); else battBulgePopup.scheduleClose(); }
    }

    BatteryBulgeContent { id: battContent;  }
}
