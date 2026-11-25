import QtQuick
import QtQuick.Shapes

// One recyclable cell group: a single SVG path, flat / gradient fill or open stroke
Shape {
    id: slot
    property string svg: ""
    property color col: "transparent"
    property real sw: 0
    property bool open: false
    property bool curve: false
    property var tracker: null
    property bool counted: false
    function track() {
        var p = visible && status === Shape.Processing;
        if (p === counted) return;
        counted = p;
        if (tracker) tracker.pendingSlots += p ? 1 : -1;
    }
    onStatusChanged: track()
    onVisibleChanged: track()
    Component.onDestruction: if (counted && tracker) tracker.pendingSlots--
    property string gtype: ""
    property real gx1: 0
    property real gy1: 0
    property real gx2: 0
    property real gy2: 0
    property real gr: 1
    property real gfx: 0
    property real gfy: 0
    property real p0: 0
    property real p1: 1
    property real p2: 1
    property real p3: 1
    property color c0: "transparent"
    property color c1: "transparent"
    property color c2: "transparent"
    property color c3: "transparent"
    readonly property bool stroked: sw > 0 || open
    property RadialGradient rg: RadialGradient {
        centerX: slot.gx1; centerY: slot.gy1; centerRadius: slot.gr; focalX: slot.gfx; focalY: slot.gfy
        GradientStop { position: slot.p0; color: slot.c0 }
        GradientStop { position: slot.p1; color: slot.c1 }
        GradientStop { position: slot.p2; color: slot.c2 }
        GradientStop { position: slot.p3; color: slot.c3 }
    }
    property LinearGradient lg: LinearGradient {
        x1: slot.gx1; y1: slot.gy1; x2: slot.gx2; y2: slot.gy2
        GradientStop { position: slot.p0; color: slot.c0 }
        GradientStop { position: slot.p1; color: slot.c1 }
        GradientStop { position: slot.p2; color: slot.c2 }
        GradientStop { position: slot.p3; color: slot.c3 }
    }
    antialiasing: true
    preferredRendererType: curve ? Shape.CurveRenderer : Shape.GeometryRenderer
    ShapePath {
        fillRule: ShapePath.WindingFill
        pathHints: slot.col.a >= 1 || slot.gtype !== "" ? ShapePath.PathLinear | ShapePath.PathNonIntersecting : ShapePath.PathLinear
        fillColor: slot.stroked ? "transparent" : slot.col
        fillGradient: slot.stroked ? null : slot.gtype === "r" ? slot.rg : slot.gtype === "l" ? slot.lg : null
        strokeColor: slot.stroked ? slot.col : "transparent"
        strokeWidth: slot.stroked ? Math.max(1, slot.sw) : -1
        joinStyle: ShapePath.RoundJoin
        capStyle: ShapePath.RoundCap
        PathSvg { path: slot.svg }
    }
}
