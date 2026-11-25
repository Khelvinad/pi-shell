import QtQuick
import ".."
import "../ui"
import "WxLogic.js" as Wx

// Sun path between sunrise and sunset: dashed arc, travelled part solid, the sun slides to "now" on entry
Rectangle {
    id: sa
    property real enter: 1
    readonly property var ex: globalState.weatherExtra || ({})
    readonly property int rise: Wx.minutes(ex.sunrise)
    readonly property int set: Wx.minutes(ex.sunset)
    property int nowMin: { var d = new Date(); return d.getHours() * 60 + d.getMinutes(); }
    Timer { interval: 60000; running: sa.visible; repeat: true; onTriggered: { var d = new Date(); sa.nowMin = d.getHours() * 60 + d.getMinutes(); } }
    readonly property bool known: rise >= 0 && set > rise
    readonly property bool day: known && nowMin >= rise && nowMin <= set
    readonly property real f: !known ? 0 : Wx.clamp01((nowMin - rise) / (set - rise))
    readonly property real shown: f * enter
    radius: m3.cWidget(22)
    color: m3.cardTile

    function dur(m) {
        var h = Math.floor(m / 60), mm = m % 60;
        return h > 0 ? tr("wb_hm").replace("%1", h).replace("%2", mm) : mm + " min";
    }
    readonly property string capValue: !known ? "" : dur(day ? set - nowMin : (nowMin < rise ? rise - nowMin : rise + 1440 - nowMin))
    readonly property string capLabel: !known ? "" : day ? tr("wb_light_left") : tr("wb_until_sunrise")

    readonly property real cx: width / 2
    readonly property real base: height - 46
    readonly property real rx: width / 2 - 22
    readonly property real ry: Math.min(base - 64, rx * 0.8)

    Canvas {
        id: arc
        anchors.fill: parent
        readonly property var _key: [sa.shown, sa.day, width, height, m3.tertiary, m3.outline]
        on_KeyChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            function pt(t) { var a = Math.PI * (1 - t); return [sa.cx + sa.rx * Math.cos(a), sa.base - sa.ry * Math.sin(a)]; }
            ctx.strokeStyle = m3.css(m3.alpha(m3.outline, 0.5)); ctx.lineWidth = 1.5;
            ctx.beginPath(); ctx.moveTo(10, sa.base); ctx.lineTo(sa.width - 10, sa.base); ctx.stroke();
            ctx.strokeStyle = m3.css(m3.alpha(m3.outline, 0.7)); ctx.setLineDash([1, 7]); ctx.lineWidth = 3.5; ctx.lineCap = "round";
            ctx.beginPath();
            for (var i = 0; i <= 60; i++) { var p = pt(i / 60); if (i === 0) ctx.moveTo(p[0], p[1]); else ctx.lineTo(p[0], p[1]); }
            ctx.stroke(); ctx.setLineDash([]);
            if (!sa.known) return;
            ctx.strokeStyle = m3.css(m3.tertiary); ctx.lineWidth = 4;
            ctx.beginPath();
            var n = Math.max(1, Math.round(60 * sa.shown));
            for (var j = 0; j <= n; j++) { var q = pt(sa.shown * j / n); if (j === 0) ctx.moveTo(q[0], q[1]); else ctx.lineTo(q[0], q[1]); }
            ctx.stroke();
            var s = pt(sa.shown);
            ctx.fillStyle = m3.css(m3.alpha(m3.tertiary, 0.22));
            ctx.beginPath(); ctx.arc(s[0], s[1], 14, 0, Math.PI * 2); ctx.fill();
            ctx.fillStyle = m3.css(sa.day ? m3.tertiary : m3.outline);
            ctx.beginPath(); ctx.arc(s[0], s[1], 8, 0, Math.PI * 2); ctx.fill();
        }
    }
    Column {
        x: 14; y: 12
        width: sa.width - 28
        spacing: 0
        Text {
            width: Math.min(implicitWidth, parent.width)
            text: sa.capValue
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(18 * globalState.fontScale); font.weight: Font.Bold
            color: m3.inkSurface
            elide: Text.ElideRight; Marquee {}
        }
        Text {
            width: Math.min(implicitWidth, parent.width)
            text: sa.capLabel
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
            color: m3.inkSurfaceVariant
            elide: Text.ElideRight; Marquee {}
        }
    }
    Column {
        x: 12; y: sa.base + 6
        Text { text: tr("wb_sunrise"); font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); color: m3.inkSurfaceVariant }
        Text { text: Wx.clockText(sa.rise, globalState.clockFormat24h); font.family: globalState.fontPrimary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold; color: m3.inkSurface }
    }
    Column {
        anchors.right: parent.right; anchors.rightMargin: 12
        y: sa.base + 6
        Text { anchors.right: parent.right; text: tr("wb_sunset"); font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); color: m3.inkSurfaceVariant }
        Text { anchors.right: parent.right; text: Wx.clockText(sa.set, globalState.clockFormat24h); font.family: globalState.fontPrimary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold; color: m3.inkSurface }
    }
}
