import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: guide
    readonly property var rect: globalState.alloySnapRect
    readonly property var targetScreen: {
        var name = rect ? rect.monitor : "";
        var screens = Quickshell.screens;
        for (var i = 0; i < screens.length; ++i)
            if (screens[i].name === name) return screens[i];
        return null;
    }
    screen: targetScreen
    visible: targetScreen !== null && rect !== null
    WlrLayershell.namespace: "pi-alloy-snap-preview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors.top: true; anchors.bottom: true; anchors.left: true; anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    Rectangle {
        x: guide.rect ? guide.rect.x : 0
        y: guide.rect ? guide.rect.y : 0
        width: guide.rect ? guide.rect.w : 0
        height: guide.rect ? guide.rect.h : 0
        radius: 8
        color: Qt.rgba(pal.primary.r, pal.primary.g, pal.primary.b, .08)
        border.width: 2
        border.color: pal.primary
    }
}
