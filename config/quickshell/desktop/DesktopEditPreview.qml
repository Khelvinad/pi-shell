import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "WidgetTypes.js" as WT

// Editor preview input side: widget proxies and snap guides above the widgets (visuals in the backdrop)
Item {
    id: previewBox
    transform: Translate { y: desktopWidgetLayer.editEnterOffset }
    opacity: desktopWidgetLayer.editEnterOpacity
    x: desktopWidgetLayer.editPreviewBoxX
    y: desktopWidgetLayer.editPreviewBoxY
    width:  desktopWidgetLayer.editPreviewBoxW
    height: desktopWidgetLayer.editPreviewBoxH
    clip: true

    Repeater {
        model: WT.types.map(function (t) { return { type: t, item: desktopWidgetLayer[WT.rootName(t)] }; })
        delegate: DesktopEditProxy { id: editProxy }
    }

    WidgetSnapGuides { anchors.fill: parent; k: desktopWidgetLayer.editPreviewScale; z: 50 }
}
