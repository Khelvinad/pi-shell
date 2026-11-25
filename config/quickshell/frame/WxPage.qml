import QtQuick
import ".."
import "../ui"
import "WxLogic.js" as Wx

// Weather bulge page: shared-axis X transition + `prog` spring for staggered entrances via st(i)
Item {
    id: wxPage
    property int index: 0
    property int current: 0
    readonly property bool shown: index === current
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: wxPage.shown ? 260 : 120; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
    Spring { id: wxSlide; token: "spatialDefault"; target: wxPage.shown ? 0 : (wxPage.index < wxPage.current ? -48 : 48) }
    transform: Translate { x: wxSlide.value }

    Spring { id: wxProg; token: "spatialSlow"; target: 0; eps: 0.002 }
    readonly property real prog: wxProg.value
    function replay() { wxProg.snap(0); wxProg.target = 1; }
    onShownChanged: { if (shown) replay(); else wxProg.snap(0); }
    Component.onCompleted: if (shown) replay()

    // staggered 0→1 for the i-th element
    function st(i) { return Wx.clamp01((prog - i * 0.09) / 0.55); }
}
