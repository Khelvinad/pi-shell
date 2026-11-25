import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"

Item {
    id: openWindowsModule
    readonly property string hostEdge: parent && parent.barEdge !== undefined ? parent.barEdge : unifiedFrame.barEdge
    readonly property bool vert: hostEdge === "left" || hostEdge === "right"
    visible: globalState.barModules.windows
    // pills bars: no pill around the strip, every app icon is its own pill
    readonly property bool pills: !!(parent && parent.pillsOn)
    readonly property bool ownPills: pills
    readonly property real pillThick: pills ? parent.pillThick : 28
    readonly property real pillPad: pills ? parent.pillPad : 0
    // host bar's content scale (extra bars: contentK on their groups; main bar: barScale)
    readonly property real contentK: parent && parent.contentK !== undefined ? parent.contentK : unifiedFrame.barScale
    Layout.preferredWidth: openWindowsModule.vert ? 36 : openWindowsClip.openWindowsRow.implicitWidth - (pills ? pillThick - 28 : 0)
    Layout.preferredHeight: openWindowsModule.vert ? openWindowsClip.openWindowsRow.implicitHeight - (pills ? pillThick - 28 : 0) : 36
    Layout.alignment: Qt.AlignCenter
    Behavior on Layout.preferredWidth {
        enabled: !globalState.desktopZoomBusy && unifiedFrame.startupSettled
        M3SpringAnim { token: "spatialFast" }
    }
    Behavior on Layout.preferredHeight {
        enabled: !globalState.desktopZoomBusy && unifiedFrame.startupSettled && openWindowsModule.vert
        M3SpringAnim { token: "spatialFast" }
    }
    Behavior on x {
        enabled: !globalState.desktopZoomBusy && unifiedFrame.startupSettled && !globalState.desktopEditMode
        M3SpringAnim { token: "spatialFast" }
    }

    OpenWindowsStrip { id: openWindowsClip }

}
