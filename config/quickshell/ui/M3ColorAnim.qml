import QtQuick

// ColorAnimation with the theme's standard duration and curve; instant while the palette itself is tweening
ColorAnimation {
    property int ms: m3.durDefault
    duration: m3.themeSwitching ? 0 : ms
    easing.type: Easing.BezierSpline
    easing.bezierCurve: m3.standardCurve
}
