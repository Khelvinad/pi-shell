import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../widgets"
import "../ui"

// Desktop cava on its own Bottom surface; layer order 1 behind widgets, -1 in front (one window per side)
PanelWindow {
    id: desktopCavaLayer
    property bool front: false
    WlrLayershell.namespace: front ? "iridium-desktop-cava-front" : "iridium-desktop-cava"
    WlrLayershell.layer: WlrLayer.Bottom
    readonly property string cavaEdge: globalState.desktopCavaEdge
    readonly property real cavaThick: Math.ceil(globalState.desktopCavaHeight + unifiedFrame.topBaseH)
    anchors.top:    cavaEdge !== "bottom"
    anchors.bottom: cavaEdge !== "top"
    anchors.left:   cavaEdge !== "right"
    anchors.right:  cavaEdge !== "left"
    implicitWidth:  cavaThick
    implicitHeight: cavaThick
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: globalState.prefsLoaded && globalState.desktopCavaEnabled && globalState.desktopCavaFront === front
    mask: Region {}

    DesktopCavaVis {
        anchors.fill: parent
        visible: globalState.desktopCavaEnabled && !globalState.desktopEditMode
    }

    // strip on one edge
    RevealLayer {
        screenX: desktopCavaLayer.cavaEdge === "right" ? paletteReveal.screenW / paletteReveal.dpr - desktopCavaLayer.width : 0
        screenY: desktopCavaLayer.cavaEdge === "bottom" ? paletteReveal.screenH / paletteReveal.dpr - desktopCavaLayer.height : 0
    }
}
