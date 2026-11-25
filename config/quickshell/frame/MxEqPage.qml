import QtQuick
import ".."
import "../ui"

// EQ page: preset selector + 8 bands with a response curve; the Repeater is driven by MediaPanel
WxPage {
    id: ep
    property bool vert: false
    property alias rep: nbEqRepeater
    readonly property var presets: Object.keys(rightPanelContent.mediaPanel.eqPresets)
    readonly property string active: rightPanelContent.mediaPanel.eqActivePreset
    function apply(name) { rightPanelContent.mediaPanel.applyEqPreset(name); }
    // narrow (horizontal) card: selector + picker panel over the bands; vertical card: every chip, wrapped
    readonly property bool compactPick: !ep.vert || ep.width < 330
    property bool pickerOpen: false
    onShownChanged: if (!shown) pickerOpen = false

    Item {
        id: chipsBox
        width: ep.width
        height: ep.compactPick ? 36 : chipFlow.implicitHeight
        opacity: ep.st(0)
        MxEqPresetBar {
            visible: ep.compactPick
            width: parent.width
            presets: ep.presets
            current: ep.active
            open: ep.pickerOpen
            onPick: (n) => ep.apply(n)
            onToggle: ep.pickerOpen = !ep.pickerOpen
        }
        Flow {
            id: chipFlow
            visible: !ep.compactPick
            width: parent.width
            spacing: 6
            Repeater {
                model: ep.compactPick ? [] : ep.presets
                MxEqPresetChip {
                    required property string modelData
                    name: modelData
                    sel: ep.active === modelData
                    onPicked: ep.apply(modelData)
                }
            }
        }
    }

    Item {
        id: bandsBox
        y: chipsBox.height + 12
        width: ep.width
        height: ep.height - y
        opacity: ep.st(1)
        readonly property real colW: width / 8

        // response curve through the handles (behind the bands)
        Canvas {
            id: curve
            anchors.fill: parent
            property color c1: m3.primary
            onC1Changed: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                var pts = [];
                for (var i = 0; i < nbEqRepeater.count; i++) {
                    var b = nbEqRepeater.itemAt(i);
                    if (!b) return;
                    pts.push({ x: bandsBox.colW * (i + 0.5), y: b.handleY });
                }
                if (pts.length < 2) return;
                ctx.beginPath();
                ctx.moveTo(pts[0].x, pts[0].y);
                for (var k = 0; k < pts.length - 1; k++) {
                    var p0 = pts[Math.max(0, k - 1)], p1 = pts[k], p2 = pts[k + 1], p3 = pts[Math.min(pts.length - 1, k + 2)];
                    ctx.bezierCurveTo(p1.x + (p2.x - p0.x) / 6, p1.y + (p2.y - p0.y) / 6,
                                      p2.x - (p3.x - p1.x) / 6, p2.y - (p3.y - p1.y) / 6, p2.x, p2.y);
                }
                ctx.lineWidth = 3;
                ctx.lineCap = "round";
                ctx.strokeStyle = Qt.rgba(c1.r, c1.g, c1.b, 0.45);
                ctx.stroke();
            }
        }
        Row {
            anchors.fill: parent
            Repeater {
                id: nbEqRepeater
                model: rightPanelContent.mediaPanel.eqBandLabels
                MxEqBand {
                    required property string modelData
                    required property int index
                    width: bandsBox.colW
                    height: bandsBox.height
                    bandLabel: modelData
                    onDisplayValChanged: curve.requestPaint()
                    onDragged: (v) => rightPanelContent.mediaPanel.onNotchBulgeEqBandDragged(v)
                    onDragActive: (active) => rightPanelContent.mediaPanel.setEqDragging(active)
                }
            }
        }
    }

    // every preset over the bands; picking one applies it and closes
    Rectangle {
        id: picker
        y: bandsBox.y
        width: ep.width
        height: bandsBox.height
        radius: m3.cWidget(20)
        color: m3.cardTile
        Spring { id: pickS; token: "spatialFast"; target: ep.pickerOpen ? 1 : 0 }
        opacity: Math.max(0, Math.min(1, pickS.value))
        visible: opacity > 0.02
        scale: 0.92 + 0.08 * pickS.value
        transformOrigin: Item.Top
        MouseArea { anchors.fill: parent; onClicked: ep.pickerOpen = false; onWheel: (w) => w.accepted = true }
        Flow {
            id: pickFlow
            x: 12; y: 12
            width: parent.width - 24
            spacing: 6
            Repeater {
                model: ep.compactPick ? ep.presets : []
                MxEqPresetChip {
                    required property string modelData
                    required property int index
                    name: modelData
                    sel: ep.active === modelData
                    opacity: Math.max(0, Math.min(1, pickS.value * 1.6 - index * 0.08))
                    onPicked: { ep.apply(modelData); ep.pickerOpen = false; }
                }
            }
        }
    }
}
