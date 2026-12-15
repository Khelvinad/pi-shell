import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

// Draggable, resizable stand-in for a widget in the desktop editor preview
Item {
    id: editProxy
    required property var modelData
    visible: globalState[desktopWidgetMenu.enabledPropFor(modelData.type)]
    property real dragOffsetX: 0
    property real dragOffsetY: 0
    x: modelData.item.x * desktopWidgetLayer.editPreviewScale + dragOffsetX
    y: modelData.item.y * desktopWidgetLayer.editPreviewScale + dragOffsetY
    width:  modelData.item.width  * desktopWidgetLayer.editPreviewScale
    height: modelData.item.height * desktopWidgetLayer.editPreviewScale

    readonly property string scaleProp:  desktopWidgetMenu.scalePropFor(modelData.type)
    readonly property string widthProp:  desktopWidgetMenu.widthPropFor(modelData.type)
    readonly property string heightProp: desktopWidgetMenu.heightPropFor(modelData.type)
    readonly property bool freeResize: widthProp !== ""
    readonly property bool selected: desktopEditorPopup.selectedType === modelData.type
    onVisibleChanged: if (!visible && selected) desktopEditorPopup.selectedType = ""

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: m3.cWidget(8)
        color: "transparent"
        border.color: pal.primary
        border.width: editProxy.selected ? 3 : 2
        visible: editProxyHover.hovered || editProxyArea.pressed || editProxy.selected
    }

    HoverHandler { id: editProxyHover }
    MouseArea {
        id: editProxyArea
        anchors.fill: parent
        cursorShape: Qt.SizeAllCursor
        property real startGX: 0
        property real startGY: 0
        property real travel: 0
        property real rawX: 0
        property real rawY: 0
        property var alloyBefore: null
        onPressed: (mouse) => {
            var gp = editProxyArea.mapToItem(previewBox, mouse.x, mouse.y);
            startGX = gp.x; startGY = gp.y;
            travel = 0;
            alloyBefore = desktopWidgetLayer.alloyWidgetSnapshot();
            rawX = editProxy.modelData.item.x; rawY = editProxy.modelData.item.y;
        }
        onPositionChanged: (mouse) => {
            if (!editProxyArea.pressed) return;
            var k = desktopWidgetLayer.editPreviewScale, it = editProxy.modelData.item;
            var gp = editProxyArea.mapToItem(previewBox, mouse.x, mouse.y);
            travel += Math.abs(gp.x - startGX) + Math.abs(gp.y - startGY);
            rawX += (gp.x - startGX) / k; rawY += (gp.y - startGY) / k;
            startGX = gp.x; startGY = gp.y;
            if (travel < 5) return;
            var r = desktopWidgetLayer.placement.move(it, rawX, rawY);
            editProxy.dragOffsetX = (r.x - it.x) * k;
            editProxy.dragOffsetY = (r.y - it.y) * k;
        }
        onReleased: {
            if (travel < 5) {
                editProxy.dragOffsetX = 0;
                editProxy.dragOffsetY = 0;
                var ty = editProxy.modelData.type;
                desktopEditorPopup.selectedType = desktopEditorPopup.selectedType === ty ? "" : ty;
                return;
            }
            var k = desktopWidgetLayer.editPreviewScale, it = editProxy.modelData.item;
            var xProp = desktopWidgetMenu.xPropFor(editProxy.modelData.type);
            var yProp = desktopWidgetMenu.yPropFor(editProxy.modelData.type);
            if (xProp !== "" && yProp !== "") {
                var p = desktopWidgetLayer.placement.place(it, globalState[xProp] + editProxy.dragOffsetX / k, globalState[yProp] + editProxy.dragOffsetY / k);
                globalState[xProp] = Math.round(p.x);
                globalState[yProp] = Math.round(p.y);
                desktopWidgetLayer.alloyRecordWidgetChange(alloyBefore);
                savePrefs();
            }
            desktopWidgetLayer.placement.clear();
            editProxy.dragOffsetX = 0;
            editProxy.dragOffsetY = 0;
        }
        onCanceled: { desktopWidgetLayer.placement.clear(); editProxy.dragOffsetX = 0; editProxy.dragOffsetY = 0; }
    }

    readonly property bool showHandles: editProxyHover.hovered || editProxyArea.pressed || editProxy.selected
    readonly property real gripT: 18
    readonly property real gripC: 30

    WidgetResizeGrip { proxy: editProxy; only: "h"; isRight: false; x: -editProxy.gripT / 2; y: editProxy.gripC / 2; width: editProxy.gripT; height: Math.max(0, editProxy.height - editProxy.gripC) }
    WidgetResizeGrip { proxy: editProxy; only: "h"; isRight: true;  x: editProxy.width - editProxy.gripT / 2; y: editProxy.gripC / 2; width: editProxy.gripT; height: Math.max(0, editProxy.height - editProxy.gripC) }
    WidgetResizeGrip { proxy: editProxy; only: "v"; isBottom: false; y: -editProxy.gripT / 2; x: editProxy.gripC / 2; height: editProxy.gripT; width: Math.max(0, editProxy.width - editProxy.gripC) }
    WidgetResizeGrip { proxy: editProxy; only: "v"; isBottom: true;  y: editProxy.height - editProxy.gripT / 2; x: editProxy.gripC / 2; height: editProxy.gripT; width: Math.max(0, editProxy.width - editProxy.gripC) }
    Repeater {
        model: ["br", "bl", "tr", "tl"]
        delegate: WidgetResizeGrip {
            required property string modelData
            proxy: editProxy
            isRight: modelData === "br" || modelData === "tr"
            isBottom: modelData === "br" || modelData === "bl"
            width: editProxy.gripC; height: editProxy.gripC
            x: isRight ? editProxy.width - width / 2 : -width / 2
            y: isBottom ? editProxy.height - height / 2 : -height / 2
        }
    }
}
