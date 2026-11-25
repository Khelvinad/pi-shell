import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"

// Edit mode dim + preview wallpaper / bar zones on their own surface under the widgets (layer order 1)
PanelWindow {
    id: editBackdrop
    WlrLayershell.namespace: "quickshell:edit-backdrop"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors.top:    true
    anchors.bottom: true
    anchors.left:   true
    anchors.right:  true
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.6 * desktopWidgetLayer.editEnterOpacity
    }

    Rectangle {
        id: previewBg
        transform: Translate { y: desktopWidgetLayer.editEnterOffset }
        opacity: desktopWidgetLayer.editEnterOpacity
        x: desktopWidgetLayer.editPreviewBoxX
        y: desktopWidgetLayer.editPreviewBoxY
        width:  desktopWidgetLayer.editPreviewBoxW
        height: desktopWidgetLayer.editPreviewBoxH
        radius: m3.cWidget(18)
        clip: true
        color: "#1a1a1a"
        border.width: 3
        border.color: pal.primary

        Image {
            anchors.fill: parent
            source: {
                if (!globalState.desktopEditMode) return "";
                var s = globalState.currentWallpaperStill !== "" ? globalState.currentWallpaperStill : globalState.currentWallpaper;
                return s !== "" ? "file://" + s : "";
            }
            sourceSize.width: 1280
            fillMode: Image.PreserveAspectCrop
            smooth: true; asynchronous: true; cache: false
        }

        Repeater {
            model: globalState.barEdgeKeys
            Item {
                id: previewBarZone
                required property string modelData
                readonly property real sc: desktopWidgetLayer.editPreviewScale
                readonly property string edge: modelData
                readonly property bool vert: edge === "left" || edge === "right"
                readonly property bool island: barStyleOf(edge) === "island"
                readonly property real th: barSizeAt(edge) * sc
                readonly property real alongFull: vert ? parent.height : parent.width
                readonly property real along: island ? Math.min(alongFull, unifiedFrame.islandNotchHalfWidth * 2 * sc) : alongFull
                visible: !globalState.barEdgeFree(edge)
                x: edge === "left" ? 0 : edge === "right" ? parent.width - th : (parent.width - along) / 2
                y: edge === "top" ? 0 : edge === "bottom" ? parent.height - th : (parent.height - along) / 2
                width:  vert ? th : along
                height: vert ? along : th
                Rectangle {
                    anchors.fill: parent
                    radius: m3.cWidget(previewBarZone.island ? previewBarZone.th / 2 : 0)
                    color: "#000000"
                    opacity: 0.42
                }
                Rectangle {
                    anchors.fill: parent
                    radius: m3.cWidget(previewBarZone.island ? previewBarZone.th / 2 : 0)
                    color: "transparent"
                    border.width: globalState.barEditEdge === previewBarZone.edge ? 2 : 1
                    border.color: ga(pal.primary, globalState.barEditEdge === previewBarZone.edge ? 1 : 0.55)
                }
            }
        }
    }
}
