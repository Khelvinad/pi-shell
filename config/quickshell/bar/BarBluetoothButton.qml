import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"

// Bar button for Bluetooth: hover shows the device bulge, click opens settings
Item {
    id: btBtn
    readonly property string hostEdge: parent && parent.barEdge !== undefined ? parent.barEdge : unifiedFrame.barEdge
    readonly property bool vert: hostEdge === "left" || hostEdge === "right"
    Layout.alignment: Qt.AlignCenter
    visible: globalState.barModules.bluetooth
    width: 28; height: 28
    EBarSlot { anchors.fill: parent; active: netBulgePopup.isOpen && globalState.netBulgeKind === "bt" && netBulgePopup.trigger === btBtn; hovered: btBtnHover.hovered }
    Text {
        anchors.centerIn: parent
        text: "\ue1a7"
        font.family: "Material Symbols Rounded"; font.pixelSize: 15
        color: globalState.netBluetoothEnabled ? pal.primary : pal.muted
        opacity: globalState.glassMode ? 0.88 : 1.0
        Behavior on color { M3ColorAnim {} }
    }
    HoverHandler {
        id: btBtnHover
        onHoveredChanged: {
            if (hovered) netBulgePopup.showFor("bt", parent);
            else netBulgePopup.scheduleClose();
        }
    }
    MouseArea {
        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
        onClicked: netBulgePopup.openSettings()
    }
}
