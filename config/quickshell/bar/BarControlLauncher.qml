import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Control center button for any bar: opens the control center like the main bar's button
Rectangle {
    id: controlLauncher
    readonly property string hostEdge: parent && parent.barEdge !== undefined ? parent.barEdge : unifiedFrame.barEdge
    readonly property bool vert: hostEdge === "left" || hostEdge === "right"
    readonly property bool panelOpen: (unifiedFrame.islandMode && !globalState.ccFloat) ? globalState.islandControlOpen : globalState.notchControlOpen
    visible: globalState.barModules.control
    implicitWidth: 28; implicitHeight: 28
    radius: m3.cBar(ccMa.pressed ? 6 : (panelOpen ? 9 : 14))
    Behavior on radius { M3SpringAnim { token: "spatialFast" } }
    Layout.alignment: Qt.AlignCenter
    color: {
        var c = panelOpen ? pal.primary : pal.secondaryCont;
        if (!panelOpen && parent && parent.pillsOn) return "transparent";
        return (globalState.glassMode && !panelOpen) ? ga(c, 0.6) : c;
    }
    Behavior on color { M3ColorAnim {} }

    Text {
        anchors.centerIn: parent
        text: ""
        font.family: "Material Symbols Rounded"; font.pixelSize: 15
        color: controlLauncher.panelOpen ? pal.colorOnPrimary : pal.colorOnSurfVar
    }
    MouseArea {
        id: ccMa
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (globalState.desktopEditMode) return;
            if (globalState.ccFloat || !unifiedFrame.islandMode) globalState.toggleNotchControl();
            else globalState.toggleIslandControl();
        }
    }
}
