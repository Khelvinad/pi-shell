import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: toastShadowWindow
    property alias toastShadowRoot: toastShadowRoot
    WlrLayershell.namespace: "iridium-shadow-toasts"
    readonly property real extraW: 80
    anchors.top:    true
    anchors.right:  true
    anchors.bottom: true
    implicitWidth: 320 + extraW
    exclusiveZone: 0
    color: "transparent"
    mask: Region {}
    visible: globalState.prefsLoaded && globalState.shellShadowNotifsOn && toastWindow.visible
    Item { id: toastShadowRoot; anchors.fill: parent; visible: globalState.shellShadowNotifsOn }
}
