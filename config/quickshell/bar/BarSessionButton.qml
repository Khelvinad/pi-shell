import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"

// Bar button that opens the power menu bulge from this bar
Item {
    id: sessionBtnWrap
    readonly property string hostEdge: parent && parent.barEdge !== undefined ? parent.barEdge : unifiedFrame.barEdge
    readonly property bool vert: hostEdge === "left" || hostEdge === "right"
    readonly property bool menuOpen: globalState.powerMenuOpen && powerMenuPopup.anchorItem === sessionBtnWrap
    Layout.alignment: Qt.AlignCenter
    visible: globalState.barModules.session
    width: 28; height: 28

    Rectangle {
        id: sessionBtn
        anchors.fill: parent
        radius: m3.cBar(sessionBtnWrap.menuOpen ? 9 : 14)
        Behavior on radius { M3SpringAnim { token: "spatialFast" } }
        color: {
            var c = sessionBtnWrap.menuOpen ? pal.primary : pal.secondaryCont;
            if (!sessionBtnWrap.menuOpen && sessionBtnWrap.parent && sessionBtnWrap.parent.pillsOn) return "transparent";
            return (globalState.glassMode && !sessionBtnWrap.menuOpen) ? ga(c, 0.6) : c;
        }
        Behavior on color { M3ColorAnim {} }

        Text {
            anchors.centerIn: parent
            text: "\ue8ac"
            font.family: "Material Symbols Rounded"; font.pixelSize: 16
            color: sessionBtnWrap.menuOpen ? pal.colorOnPrimary : pal.colorOnSurfVar
            opacity: globalState.glassMode ? 0.88 : 1.0
            Behavior on color { M3ColorAnim {} }
        }

        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    powerMenuPopup.trigger = sessionBtnWrap;
                    globalState.closeOthers("power");
                    globalState.powerMenuOpen = true;
                }
            }
        }
    }
}
