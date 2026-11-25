import QtQuick
import QtQuick.Window

Canvas {
    id: sv
    property var mp: null
    property string from: "Circle"
    property string to: "Circle"
    property real t: 1
    property real rot: 0
    property real inset: 0.92
    property color fill: mp.cPrimary
    property color fill2: "transparent"
    property color stroke: "transparent"
    implicitWidth: 64
    implicitHeight: 64
    onFromChanged: requestPaint()
    onToChanged: requestPaint()
    onTChanged: requestPaint()
    onRotChanged: requestPaint()
    onFillChanged: requestPaint()
    onFill2Changed: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const s = Math.min(width, height) / 2 * inset
        mp.shp.draw(ctx, from, to, t, width / 2, height / 2, s, rot)
        if (fill2.a > 0) {
            const g = ctx.createLinearGradient(0, 0, width, height)
            g.addColorStop(0, mp.css(fill)); g.addColorStop(1, mp.css(fill2))
            ctx.fillStyle = g
        } else ctx.fillStyle = mp.css(fill)
        ctx.fill()
        if (stroke.a > 0) { ctx.lineWidth = 2; ctx.strokeStyle = mp.css(stroke); ctx.stroke() }
    }
}
