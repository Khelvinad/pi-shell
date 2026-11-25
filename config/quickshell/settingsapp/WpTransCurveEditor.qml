import QtQuick
import QtQuick.Layouts
import "../ui"
import "../services/wp-trans.js" as WpTrans

// Bezier curve presets for awww: pick, drag the handles, rename, add or delete
ColumnLayout {
    id: wce
    property real timeFrac: 0
    readonly property var b: globalState.wpTransBezier
    readonly property var cur: globalState.wpTransCurves[globalState.wpTransCurve] || null
    Layout.fillWidth: true
    spacing: 10

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Text { text: "show_chart"; font.family: "Material Symbols Rounded"; font.pixelSize: 16; color: pal.primary }
        Text {
            Layout.fillWidth: true
            text: tr("wpt_curve")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: pal.colorOnSurfVar
        }
        EButton { text: tr("wpt_reset"); icon: "restart_alt"; variant: "text"; size: "xs"; onClicked: wpTransResetCurves() }
    }

    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: globalState.wpTransCurves
            delegate: EChip {
                required property var modelData
                required property int index
                text: modelData.name
                selected: index === globalState.wpTransCurve
                onClicked: wpTransSelectCurve(index)
            }
        }
        EChip { text: tr("wpt_add"); icon: "add"; filter: false; onClicked: wpTransAddCurve(tr("wpt_custom")) }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 16

        Item {
            id: graph
            Layout.preferredWidth: 220; Layout.preferredHeight: 220
            readonly property real m: 14
            readonly property real lo: -0.25
            readonly property real hi: 1.25
            function px(x) { return m + x * (width - 2 * m); }
            function py(y) { return height - m - (y - lo) / (hi - lo) * (height - 2 * m); }
            function vx(p) { return Math.max(0, Math.min(1, (p - m) / (width - 2 * m))); }
            function vy(p) { return Math.max(lo, Math.min(hi, lo + (height - m - p) / (height - 2 * m) * (hi - lo))); }

            Rectangle {
                anchors.fill: parent
                radius: m3.corner(20)
                color: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
            }
            Canvas {
                id: graphCanvas
                anchors.fill: parent
                readonly property var dep: [wce.b, wce.timeFrac, pal.primary, pal.tertiary]
                onDepChanged: requestPaint()
                onPaint: {
                    var ctx = getContext("2d"); ctx.reset();
                    var b = wce.b, X = graph.px, Y = graph.py;
                    ctx.strokeStyle = m3.css(Qt.rgba(pal.colorOnSurfVar.r, pal.colorOnSurfVar.g, pal.colorOnSurfVar.b, 0.25)); ctx.lineWidth = 1;
                    ctx.strokeRect(X(0), Y(1), X(1) - X(0), Y(0) - Y(1));
                    ctx.beginPath(); ctx.moveTo(X(0), Y(0)); ctx.lineTo(X(b[0]), Y(b[1])); ctx.moveTo(X(1), Y(1)); ctx.lineTo(X(b[2]), Y(b[3])); ctx.stroke();
                    ctx.strokeStyle = m3.css(pal.primary); ctx.lineWidth = 3; ctx.lineCap = "round";
                    ctx.beginPath(); ctx.moveTo(X(0), Y(0)); ctx.bezierCurveTo(X(b[0]), Y(b[1]), X(b[2]), Y(b[3]), X(1), Y(1)); ctx.stroke();
                    var tf = wce.timeFrac;
                    ctx.fillStyle = m3.css(pal.tertiary);
                    ctx.beginPath(); ctx.arc(X(tf), Y(WpTrans.ease(b, tf)), 5, 0, 2 * Math.PI); ctx.fill();
                }
            }
            Repeater {
                model: 2
                delegate: Rectangle {
                    id: handle
                    required property int index
                    readonly property real bx: wce.b[index * 2]
                    readonly property real by: wce.b[index * 2 + 1]
                    width: 18; height: 18; radius: 9
                    x: graph.px(bx) - 9; y: graph.py(Math.max(graph.lo, Math.min(graph.hi, by))) - 9
                    color: hMa.pressed || hMa.containsMouse ? pal.primary : pal.surfacePop
                    border.width: 3; border.color: pal.primary
                    MouseArea {
                        id: hMa
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.SizeAllCursor
                        preventStealing: true
                        function move(m, done) {
                            var p = mapToItem(graph, m.x, m.y), nb = wce.b.slice();
                            nb[handle.index * 2] = graph.vx(p.x); nb[handle.index * 2 + 1] = graph.vy(p.y);
                            wpTransEditCurve(nb, done);
                        }
                        onPositionChanged: (m) => { if (pressed) move(m, false); }
                        onReleased: (m) => move(m, true)
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: 8
            WpTransField {
                label: tr("wpt_curve_name")
                value: wce.cur ? wce.cur.name : ""
                onSubmitted: (s) => wpTransRenameCurve(s)
            }
            WpTransField {
                label: "cubic-bezier"
                value: wce.b.map(function (v) { return +v.toFixed(3); }).join(", ")
                onSubmitted: (s) => {
                    var p = s.replace(/[()a-z\-]*bezier/i, "").split(/[\s,()]+/).filter(function (x) { return x !== ""; }).map(Number);
                    if (p.length === 4 && p.every(isFinite)) wpTransEditCurve(p, true);
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text {
                    Layout.fillWidth: true
                    text: tr("wpt_curve_hint")
                    wrapMode: Text.WordWrap
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
                    color: pal.muted
                }
                EButton {
                    text: tr("wpt_delete"); icon: "delete"; variant: "tonal"; size: "xs"
                    visible: globalState.wpTransCurves.length > 1
                    onClicked: wpTransDeleteCurve(globalState.wpTransCurve)
                }
            }
        }
    }
}
