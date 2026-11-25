import QtQuick
import ".."
import "../ui"
import "WxLogic.js" as Wx

// Activity: last 40 s of CPU / GPU / memory with a hover cursor, plus per-core bars
WxPage {
    id: ap
    property bool vert: false
    readonly property var series: [
        { key: "cpu", label: "CPU",            color: m3.primary,   data: sysMonHist.cpu },
        { key: "gpu", label: "GPU",            color: m3.tertiary,  data: sysMonHist.gpu },
        { key: "ram", label: "RAM",            color: m3.secondary, data: sysMonHist.ram }
    ]
    property var on: ({ cpu: true, gpu: globalState.gpuPercent >= 0, ram: true })
    function toggle(k) { var o = Object.assign({}, on); o[k] = !o[k]; on = o; }
    property int hoverIdx: -1          // index into the history, -1 = latest
    readonly property int len: sysMonHist.cpu.length
    readonly property var cores: (globalState.sysExtra || {}).cores || []

    Row {
        id: chipRow
        spacing: 6
        opacity: ap.st(0)
        Repeater {
            model: ap.series
            Rectangle {
                id: chip
                required property var modelData
                readonly property bool sel: !!ap.on[modelData.key]
                height: 30
                width: chipInner.implicitWidth + 22
                radius: m3.cCtl(sel ? 15 : 9)
                Behavior on radius { M3SpringAnim { token: "spatialFast" } }
                color: sel ? m3.alpha(modelData.color, 0.22) : "transparent"
                border.width: sel ? 0 : 1
                border.color: m3.outlineVariant
                Behavior on color { M3ColorAnim { ms: m3.durFast } }
                StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: chipMa.containsMouse; pressed: chipMa.pressed }
                Row {
                    id: chipInner
                    anchors.centerIn: parent
                    spacing: 6
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 10; height: 10; radius: chip.sel ? 5 : 2
                        color: chip.sel ? chip.modelData.color : "transparent"
                        border.width: 2; border.color: chip.modelData.color
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        readonly property var d: chip.modelData.data
                        readonly property int i: ap.hoverIdx >= 0 ? ap.hoverIdx : d.length - 1
                        text: chip.modelData.label + (d.length && i >= 0 && i < d.length ? " " + Math.round(d[i]) + "%" : "")
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Bold
                        color: m3.inkSurface
                    }
                }
                MouseArea {
                    id: chipMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ap.toggle(chip.modelData.key)
                    onWheel: (w) => w.accepted = false
                }
            }
        }
    }
    Rectangle {
        id: chartBox
        y: chipRow.height + 10
        width: parent.width
        height: parent.height - y - coreBox.height - 10
        radius: m3.cWidget(18)
        color: m3.cardTile
        opacity: ap.st(1)
        scale: 0.96 + 0.04 * ap.st(1)

        Text {
            visible: ap.len < 2
            anchors.centerIn: parent
            text: tr("mon_collecting")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale)
            color: m3.inkSurfaceVariant
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 12
            y: 8; z: 1
            text: ap.hoverIdx >= 0 ? tr("mon_ago").replace("%1", ap.len - 1 - ap.hoverIdx) : tr("mon_now")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Medium
            color: m3.inkSurfaceVariant
        }
        Canvas {
            id: chart
            anchors.fill: parent
            anchors.margins: 10
            readonly property var _key: [sysMonHist.cpu, sysMonHist.gpu, sysMonHist.ram, ap.on, ap.hoverIdx, ap.st(1), width, height, m3.primary, m3.tertiary, m3.secondary]
            on_KeyChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var W = width, H = height, N = sysMonHist.histLen;
                ctx.strokeStyle = m3.css(m3.alpha(m3.outline, 0.18)); ctx.lineWidth = 1;
                for (var g = 1; g < 4; g++) { var gy = Math.round(H * g / 4) + 0.5; ctx.beginPath(); ctx.moveTo(0, gy); ctx.lineTo(W, gy); ctx.stroke(); }
                var reveal = ap.st(1);
                for (var s = ap.series.length - 1; s >= 0; s--) {
                    var se = ap.series[s], d = se.data;
                    if (!ap.on[se.key] || d.length < 2) continue;
                    var x0 = W - (d.length - 1) * W / (N - 1);
                    var pts = [];
                    for (var i = 0; i < d.length; i++) pts.push([x0 + i * W / (N - 1), H - Math.max(0, Math.min(100, d[i])) / 100 * H * reveal]);
                    var gr = ctx.createLinearGradient(0, 0, 0, H);
                    gr.addColorStop(0, m3.css(m3.alpha(se.color, 0.28))); gr.addColorStop(1, m3.css(m3.alpha(se.color, 0)));
                    ctx.beginPath(); ctx.moveTo(pts[0][0], H);
                    for (var k = 0; k < pts.length; k++) ctx.lineTo(pts[k][0], pts[k][1]);
                    ctx.lineTo(pts[pts.length - 1][0], H); ctx.closePath();
                    ctx.fillStyle = gr; ctx.fill();
                    ctx.beginPath();
                    for (var j = 0; j < pts.length; j++) { if (j === 0) ctx.moveTo(pts[j][0], pts[j][1]); else ctx.lineTo(pts[j][0], pts[j][1]); }
                    ctx.strokeStyle = m3.css(se.color); ctx.lineWidth = 2.5; ctx.lineJoin = "round"; ctx.lineCap = "round"; ctx.stroke();
                    // marker at the cursor (or the latest sample)
                    var mi = ap.hoverIdx >= 0 ? Math.min(ap.hoverIdx, pts.length - 1) : pts.length - 1;
                    ctx.beginPath(); ctx.arc(pts[mi][0], pts[mi][1], 4.5, 0, Math.PI * 2);
                    ctx.fillStyle = m3.css(se.color); ctx.fill();
                    ctx.lineWidth = 2; ctx.strokeStyle = m3.css(m3.cardTile); ctx.stroke();
                }
                if (ap.hoverIdx >= 0 && ap.len > 1) {
                    var hx = W - (ap.len - 1 - ap.hoverIdx) * W / (N - 1);
                    ctx.strokeStyle = m3.css(m3.alpha(m3.inkSurface, 0.35)); ctx.lineWidth = 1.5; ctx.setLineDash([3, 4]);
                    ctx.beginPath(); ctx.moveTo(hx, 0); ctx.lineTo(hx, H); ctx.stroke(); ctx.setLineDash([]);
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: (m) => {
                if (ap.len < 2) return;
                var W = chart.width, N = sysMonHist.histLen;
                var back = Math.round((W - (m.x - chart.x)) / (W / (N - 1)));
                var idx = ap.len - 1 - Math.max(0, back);
                ap.hoverIdx = idx < 0 ? 0 : (idx >= ap.len - 1 ? -1 : idx);
            }
            onExited: ap.hoverIdx = -1
            onWheel: (w) => w.accepted = false
        }
    }

    Item {
        id: coreBox
        y: parent.height - height
        width: parent.width
        height: ap.vert ? 92 : 44
        opacity: ap.st(2)
        Text {
            id: coreTitle
            text: tr("mon_per_core")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Medium
            color: m3.inkSurfaceVariant
        }
        Row {
            id: coreRow
            y: coreTitle.height + 4
            width: parent.width
            height: parent.height - y
            readonly property int n: Math.max(1, ap.cores.length)
            spacing: 3
            Repeater {
                model: ap.cores
                Rectangle {
                    required property var modelData
                    required property int index
                    width: (coreRow.width - coreRow.spacing * (coreRow.n - 1)) / coreRow.n
                    height: coreRow.height
                    radius: Math.min(width / 2, 6)
                    color: m3.cardTileHi
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        radius: parent.radius
                        readonly property real v: Math.max(0, Math.min(100, modelData)) / 100
                        height: Math.max(width > 0 ? Math.min(width, 4) : 0, parent.height * v * ap.st(2 + index * 0.1))
                        Behavior on height { M3SpringAnim { token: "spatialFast" } }
                        color: v >= 0.85 ? m3.error : v >= 0.6 ? m3.tertiary : m3.primary
                    }
                }
            }
        }
    }
}
