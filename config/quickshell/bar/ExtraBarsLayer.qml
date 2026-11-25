import QtQuick
import ".."

// Fixed extra-bar slots, one per screen edge, so modules parented to them are never destroyed
Item {
    id: extraBarsLayer
    anchors.fill: parent
    readonly property bool hovered: barTop.hovered || barBottom.hovered || barLeft.hovered || barRight.hovered
    readonly property var bars: [barTop, barBottom, barLeft, barRight]
    readonly property bool revealMoving: bars.some(function (b) { return b.reveal > 0.001 && b.reveal < 0.999; })

    function barFor(edge) {
        return edge === "top" ? barTop : edge === "bottom" ? barBottom : edge === "left" ? barLeft : barRight;
    }
    function groupFor(edge, zone) { return barFor(edge).groupFor(zone); }
    function regionItem(edge) {
        var b = barFor(edge);
        return (b.active && !globalState.frameEffectivelyHidden) ? b : null;
    }

    BarModuleCatalog { id: moduleCatalog }

    ExtraBar { id: barTop;    edge: "top" }
    ExtraBar { id: barBottom; edge: "bottom" }
    ExtraBar { id: barLeft;   edge: "left" }
    ExtraBar { id: barRight;  edge: "right" }
}
