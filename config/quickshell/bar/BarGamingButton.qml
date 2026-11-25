import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"

// Bar button that toggles the gaming panel
Item {
    id: gamingBtn
    readonly property string hostEdge: parent && parent.barEdge !== undefined ? parent.barEdge : unifiedFrame.barEdge
    readonly property bool vert: hostEdge === "left" || hostEdge === "right"
    Layout.alignment: Qt.AlignCenter
    visible: globalState.barModules.gaming
    width: 28; height: 28
    EBarSlot { anchors.fill: parent; active: globalState.gamingOpen; hovered: gamingBtnMa.containsMouse; pressed: gamingBtnMa.pressed }
    Text {
        anchors.centerIn: parent
        text: "\uea28"
        font.family: "Material Symbols Rounded"; font.pixelSize: 16
        color: globalState.gamingOpen ? pal.primary : pal.muted
        opacity: globalState.glassMode ? 0.88 : 1.0
        Behavior on color { M3ColorAnim {} }
    }
    MouseArea {
        id: gamingBtnMa
        anchors.fill: parent; cursorShape: Qt.PointingHandCursor; hoverEnabled: true
        onClicked: globalState.toggleGaming()
    }
}
