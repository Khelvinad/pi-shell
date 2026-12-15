import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"

Item {
    id: battBtn
    readonly property string hostEdge: parent && parent.barEdge !== undefined ? parent.barEdge : unifiedFrame.barEdge
    readonly property bool vert: hostEdge === "left" || hostEdge === "right"
    property alias battBtnHover: battBtnHover
    visible: globalState.barModules.battery
    Layout.alignment: Qt.AlignCenter
    implicitWidth: battBtn.vert ? 28 : battRow.implicitWidth + (globalState.hasBattery ? 16 : 12)
    implicitHeight: battBtn.vert ? battRow.implicitHeight + 6 : 28
    EBarSlot { anchors.fill: parent; active: battBulgePopup.isOpen && battBulgePopup.anchorItem === battBtn; hovered: battBtnHover.hovered; restRadius: m3.cBar(14) }

    GridLayout {
        id: battRow
        anchors.centerIn: parent
        columns: battBtn.vert ? 1 : 2
        rowSpacing: 0
        columnSpacing: 4
        opacity: globalState.glassMode ? 0.88 : 1.0
        FadeIcon {
            text: !globalState.hasBattery
            ? "\ue63c"
            : (globalState.batteryCharging || globalState.batteryPlugged)
            ? "\ue1a3"
            : globalState.batteryPercent <= globalState.battLowThreshold
            ? "\ue19c"
            : "\ue1a4"
            font.family: "Material Symbols Rounded"; font.pixelSize: 15
            color: !globalState.hasBattery ? pal.primary
            : (globalState.batteryCharging || globalState.batteryPlugged) ? pal.primary
            : globalState.batteryPercent <= globalState.battLowThreshold ? pal.error
            : pal.colorOnSurfVar
        }
        Text {
            visible: globalState.hasBattery
            Layout.alignment: Qt.AlignHCenter
            text: battBtn.vert ? ("" + globalState.batteryPercent) : (globalState.batteryPercent + "%")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round((battBtn.vert ? 10 : 15) * globalState.fontScale); font.weight: Font.Medium
            color: pal.colorOnSurfVar
        }
    }
    HoverHandler {
        id: battBtnHover
        onHoveredChanged: {
            if (globalState.desktopEditMode) return;
            if (hovered) { battBulgePopup.trigger = battBtn; battBulgePopup.show(); }
            else battBulgePopup.scheduleClose();
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: if (!globalState.desktopEditMode) { battBulgePopup.trigger = battBtn; battBulgePopup.show(); }
    }
}
